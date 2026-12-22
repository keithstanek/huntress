class CreateCore < ActiveRecord::Migration[8.1]
  def change
    create_table :tenants do |t|
      t.string :name, null: false
      t.string :industry, null: false
      t.timestamps
    end

    create_table :hosts do |t|
      t.references :tenant, null: false, foreign_key: true
      t.string :hostname, null: false
      t.string :os, null: false
      t.string :role, null: false
      t.string :status, null: false, default: "online"
      t.timestamps
      t.index [ :tenant_id, :hostname ], unique: true
    end

    create_table :identities do |t|
      t.references :tenant, null: false, foreign_key: true
      t.string :upn, null: false
      t.string :display_name, null: false
      t.string :title, null: false
      t.string :status, null: false, default: "active"
      t.timestamps
      t.index [ :tenant_id, :upn ], unique: true
    end

    create_table :signals do |t|
      t.references :tenant, null: false, foreign_key: true
      t.references :host, foreign_key: true
      t.references :identity, foreign_key: true
      t.string :source, null: false
      t.string :rule, null: false
      t.string :title, null: false
      t.string :severity, null: false
      t.datetime :detected_at, null: false
      t.timestamps
      t.index :detected_at
    end

    create_table :telemetry_events do |t|
      t.references :tenant, null: false, foreign_key: true
      t.references :host, foreign_key: true
      t.references :identity, foreign_key: true
      t.string :kind, null: false
      t.datetime :occurred_at, null: false
      t.jsonb :payload, null: false, default: {}
      t.timestamps
      t.index [ :tenant_id, :host_id, :occurred_at ]
      t.index [ :tenant_id, :identity_id, :occurred_at ]
    end

    create_table :investigations do |t|
      t.references :tenant, null: false, foreign_key: true
      t.references :signal, null: false, foreign_key: true, index: { unique: true }
      t.string :status, null: false, default: "queued"
      t.string :verdict
      t.integer :confidence
      t.text :summary
      t.jsonb :open_questions, null: false, default: []
      t.string :escalation_reason
      t.text :escalation_detail
      t.boolean :injection_detected, null: false, default: false
      t.string :provider
      t.string :model
      t.string :prompt_version
      t.integer :input_tokens, null: false, default: 0
      t.integer :output_tokens, null: false, default: 0
      t.decimal :cost_usd, precision: 10, scale: 4, null: false, default: 0
      t.string :final_verdict
      t.string :resolution_reason
      t.datetime :started_at
      t.datetime :completed_at
      t.datetime :resolved_at
      t.timestamps
      t.index :status
    end

    create_table :investigation_steps do |t|
      t.references :tenant, null: false, foreign_key: true
      t.references :investigation, null: false, foreign_key: true
      t.integer :position, null: false
      t.string :tool, null: false
      t.jsonb :arguments, null: false, default: {}
      t.jsonb :result, null: false, default: {}
      t.boolean :failed, null: false, default: false
      t.integer :duration_ms, null: false, default: 0
      t.timestamps
      t.index [ :investigation_id, :position ], unique: true
    end

    create_table :claims do |t|
      t.references :tenant, null: false, foreign_key: true
      t.references :investigation, null: false, foreign_key: true
      t.integer :position, null: false
      t.text :statement, null: false
      t.string :technique
      t.timestamps
    end

    create_table :evidence_items do |t|
      t.references :tenant, null: false, foreign_key: true
      t.references :claim, null: false, foreign_key: true
      t.references :telemetry_event, null: false, foreign_key: true
      t.timestamps
      t.index [ :claim_id, :telemetry_event_id ], unique: true
    end

    create_table :response_actions do |t|
      t.references :tenant, null: false, foreign_key: true
      t.references :investigation, null: false, foreign_key: true
      t.string :kind, null: false
      t.string :target, null: false
      t.text :rationale, null: false
      t.string :status, null: false, default: "proposed"
      t.string :decided_by
      t.string :decision_reason
      t.datetime :decided_at
      t.timestamps
    end

    create_table :audit_logs do |t|
      t.references :tenant, null: false, foreign_key: true
      t.references :investigation, foreign_key: true
      t.string :actor, null: false
      t.string :action, null: false
      t.string :detail
      t.datetime :created_at, null: false
      t.index :created_at
    end

    create_table :eval_runs do |t|
      t.string :provider, null: false
      t.string :model, null: false
      t.string :prompt_version, null: false
      t.jsonb :results, null: false, default: []
      t.timestamps
    end
  end
end
