module Agent
  module Engines
    # A deterministic rules engine behind the same interface as Claude. It keeps
    # the demo and tests free of API keys, and gives the evals a floor that a
    # model has to beat. It reads real tool results; nothing here is scripted
    # per scenario.
    class Baseline
      Finding = Data.define(:score, :statement, :refs, :technique, :action) do
        def initialize(score:, statement:, refs:, technique: nil, action: nil) = super
      end

      MANAGEMENT_PARENTS = /\A(ninjarmmagent|datto-agent|intunemanagementextension|ccmexec)\.exe\z/i
      OFFICE = /\A(winword|excel|powerpnt|outlook)\.exe\z/i
      INTERPRETERS = /\A(powershell|pwsh|cmd|wscript|cscript|mshta)\.exe\z/i
      USER_WRITABLE = /\\(appdata|temp|public|downloads|programdata)\\/i
      HIDING_TERMS = /invoice|payment|wire|bank|hacked|phish/i
      NEW_DOMAIN_DAYS = 30

      def initialize(brief)
        @endpoint = brief.hostname.present?
        @asset = brief.hostname || brief.upn
        @plan = @endpoint ? endpoint_plan : identity_plan
        @events = []
      end

      def next_turn(results)
        results.each { |result| @events.concat(result.content[:events] || []) unless result.failed }
        name, arguments = @plan.shift
        return Turn.new(verdict:) unless name

        Turn.new(tool_calls: [ ToolCall.new(id: "baseline_#{@plan.size}", name:, arguments:) ])
      end

      private
        def endpoint_plan
          [ [ "get_host_context", { "hostname" => @asset } ],
            [ "get_process_tree", { "hostname" => @asset } ],
            [ "search_events", { "asset" => @asset, "kinds" => %w[network file persistence credential_access] } ] ]
        end

        def identity_plan
          [ [ "get_sign_ins", { "upn" => @asset } ],
            [ "get_mailbox_rules", { "upn" => @asset } ],
            [ "search_events", { "asset" => @asset, "kinds" => %w[oauth_grant directory] } ] ]
        end

        def verdict
          findings = @endpoint ? endpoint_findings : identity_findings
          threats = findings.select { |finding| finding.score.positive? }
          label, confidence = classify(findings.sum(&:score), threats)
          cited = %w[malicious suspicious].include?(label) ? threats : findings

          {
            "verdict" => label, "confidence" => confidence, "summary" => summary(label, cited),
            "claims" => cited.map { |f| { "statement" => f.statement, "event_ids" => f.refs, "technique" => f.technique } },
            "proposed_actions" => label == "malicious" ? actions(threats) : [],
            "open_questions" => questions(label),
            "injection_suspected" => false # InjectionScan covers this for every engine
          }
        end

        def classify(score, threats)
          return [ "malicious", [ 60 + score / 3, 97 ].min ] if score >= 60
          return [ "suspicious", 55 + score / 4 ] if score >= 30
          return [ "inconclusive", 40 ] if sensor_gap || of_kind("sensor").size == @events.size
          return [ "benign", 70 ] if threats.any? && score.positive?

          [ "benign", 92 ]
        end

        def of_kind(kind) = @events.select { |event| event[:kind] == kind }

        def sensor_gap = of_kind("sensor").find { |event| event[:data]["state"] == "gap" }

        def endpoint_findings
          process_findings + credential_findings + persistence_findings + network_findings + gap_findings
        end

        def process_findings
          of_kind("process").filter_map do |event|
            p = event[:data]
            command = p["command_line"].to_s
            if p["parent"].to_s.match?(MANAGEMENT_PARENTS)
              found(-40, "#{p["name"]} was started by the management agent #{p["parent"]}", event)
            elsif command.match?(/vssadmin.*delete shadows|wbadmin delete|recoveryenabled no/i)
              found(70, "#{p["name"]} removed backups or recovery options, which often comes just before ransomware", event, "T1490", "isolate_host")
            elsif p["parent"].to_s.match?(OFFICE) && p["name"].to_s.match?(INTERPRETERS)
              found(45, "#{p["parent"]} launched #{p["name"]}, which Office documents rarely need to do", event, "T1204.002", "isolate_host")
            elsif command.match?(/\s-(e|en|enc|encodedcommand)\s/i)
              found(35, "PowerShell ran an encoded command that hides what it does", event, "T1059.001", "isolate_host")
            elsif command.match?(/downloadstring|downloadfile|invoke-webrequest|\biwr\b/i)
              found(35, "A script downloaded content from the internet", event, "T1105", "isolate_host")
            elsif p["path"].to_s.match?(USER_WRITABLE) && p["signed"] == false
              found(30, "An unsigned program, #{p["name"]}, ran from a user-writable folder", event, "T1036.005")
            elsif p["signed"]
              found(0, "#{p["name"]} is signed by #{p["signer"]} and was started by #{p["parent"]}", event)
            end
          end
        end

        def credential_findings
          of_kind("credential_access").map do |event|
            p = event[:data]
            found(65, "#{p["process"]} read the memory of #{p["target"]}, where credentials are held", event, "T1003.001", "isolate_host")
          end
        end

        def persistence_findings
          of_kind("persistence").filter_map do |event|
            p = event[:data]
            next unless p["target"].to_s.match?(USER_WRITABLE)

            found(30, "A #{p["mechanism"]} named “#{p["name"]}” starts a program from a user-writable folder", event, "T1053.005", "isolate_host")
          end
        end

        def network_findings
          of_kind("network").filter_map do |event|
            p = event[:data]
            next unless p["domain_age_days"]&.<=(NEW_DOMAIN_DAYS)

            found(20, "#{p["process"]} contacted #{p["destination"]}, a domain registered #{p["domain_age_days"]} days ago", event, "T1071.001")
          end
        end

        def gap_findings
          gap = sensor_gap
          gap ? [ found(0, "The sensor stopped reporting: #{gap[:data]["detail"]}", gap) ] : []
        end

        def identity_findings
          sign_in_findings + rule_findings + grant_findings + directory_findings
        end

        def sign_in_findings
          sign_ins = of_kind("sign_in")
          home = sign_ins.map { |event| event[:data]["country"] }.tally.max_by(&:last)&.first
          sign_ins.filter_map do |event|
            p = event[:data]
            if p["result"] != "Successful"
              found(0, "A sign-in from #{p["country"]} was blocked", event)
            elsif p["network_type"] == "hosting"
              found(35, "A successful sign-in came from a hosting provider in #{p["country"]}, not a home or office network", event, "T1078.004", "disable_identity")
            elsif p["country"] != home && p["device"] == "unmanaged"
              found(30, "A successful sign-in came from an unmanaged device in #{p["country"]}, away from the user's usual location", event, "T1078.004", "disable_identity")
            elsif p["country"] != home
              found(0, "The sign-in from #{p["country"]} used the user's managed device and passed MFA", event)
            end
          end.presence || sign_ins.last(1).map { |event| found(0, "Recent sign-ins all came from the user's usual location in #{event[:data]["city"]}", event) }
        end

        def rule_findings
          of_kind("mailbox_rule").map do |event|
            p = event[:data]
            if p["external_forward"]
              found(45, "An inbox rule forwards mail to an outside address", event, "T1114.003", "remove_inbox_rule")
            elsif p["conditions"].to_s.match?(HIDING_TERMS)
              found(35, "An inbox rule hides messages about payments from the user", event, "T1564.008", "remove_inbox_rule")
            else
              found(0, "The inbox rule “#{p["name"]}” only sorts mail inside the mailbox", event)
            end
          end
        end

        def grant_findings
          of_kind("oauth_grant").map do |event|
            p = event[:data]
            if p["publisher_verified"]
              found(0, "The app “#{p["app"]}” has a verified publisher", event)
            else
              found(35, "The user gave the unverified app “#{p["app"]}” access to #{Array(p["scopes"]).join(" and ")}", event, "T1528", "revoke_app_consent")
            end
          end
        end

        def directory_findings
          of_kind("directory").filter_map do |event|
            found(-30, event[:data]["detail"], event) if event[:data]["type"] == "travel_notice"
          end
        end

        def found(score, statement, event, technique = nil, action = nil)
          Finding.new(score:, statement: "#{statement.to_s.delete_suffix(".")}.", refs: [ event[:id] ], technique:, action:)
        end

        def actions(threats)
          threats.select(&:action).uniq(&:action).map do |finding|
            { "kind" => finding.action, "target" => @asset, "rationale" => finding.statement }
          end
        end

        def summary(label, findings)
          lead = {
            "malicious" => "The activity on #{@asset} matches an attack.",
            "suspicious" => "The activity on #{@asset} could be a threat, but the evidence isn't conclusive.",
            "benign" => "The activity on #{@asset} has a legitimate explanation.",
            "inconclusive" => "There isn't enough telemetry on #{@asset} to reach a verdict."
          }.fetch(label)
          [ lead, *findings.max_by(2) { |finding| finding.score.abs }.map(&:statement) ].join(" ")
        end

        def questions(label)
          case label
          when "inconclusive" then [ "What happened on #{@asset} while the sensor wasn't reporting?" ]
          when "suspicious" then [ "Can the customer confirm whether they expected this activity?" ]
          else []
          end
        end
    end
  end
end
