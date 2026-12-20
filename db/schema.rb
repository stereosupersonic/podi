# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_20_112007) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pg_stat_statements"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", precision: nil, null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "api_tokens", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.string "token_digest", null: false
    t.datetime "last_used_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["token_digest"], name: "index_api_tokens_on_token_digest", unique: true
    t.index ["user_id"], name: "index_api_tokens_on_user_id"
  end

  create_table "episodes", force: :cascade do |t|
    t.boolean "active", default: false
    t.string "artwork_url"
    t.text "chapter_marks"
    t.datetime "created_at", null: false
    t.text "description", null: false
    t.integer "downloads_count", default: 0
    t.text "image_data"
    t.text "nodes"
    t.integer "number", default: 0, null: false
    t.date "published_on"
    t.boolean "rss_feed", default: true
    t.string "slug", null: false
    t.text "tags", default: [], null: false, array: true
    t.string "title", null: false
    t.text "transcript"
    t.datetime "updated_at", null: false
    t.boolean "visible", default: true
    t.string "youtube_url"
    t.integer "youtube_views"
    t.datetime "youtube_views_fetched_at"
    t.index ["number"], name: "index_episodes_on_number", unique: true
    t.index ["published_on"], name: "index_episodes_on_published_on"
    t.index ["rss_feed"], name: "index_episodes_on_rss_feed"
    t.index ["slug"], name: "index_episodes_on_slug", unique: true
    t.index ["tags"], name: "index_episodes_on_tags", using: :gin
    t.index ["title"], name: "index_episodes_on_title", unique: true
  end

  create_table "events", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.jsonb "data"
    t.datetime "downloaded_at", precision: nil
    t.bigint "episode_id", null: false
    t.jsonb "geo_data", default: {}
    t.datetime "updated_at", null: false
    t.index ["downloaded_at"], name: "index_events_on_downloaded_at"
    t.index ["episode_id"], name: "index_events_on_episode_id"
  end

  create_table "settings", force: :cascade do |t|
    t.integer "about_episode_number", null: false
    t.string "author", null: false
    t.datetime "created_at", null: false
    t.string "default_episode_artwork_url", null: false
    t.text "description", null: false
    t.string "email", null: false
    t.string "facebook_url"
    t.string "instagram_url"
    t.string "itunes_category", null: false
    t.string "itunes_language", null: false
    t.string "itunes_sub_category", null: false
    t.string "itunes_url"
    t.string "language", null: false
    t.string "logo_url", null: false
    t.string "owner", null: false
    t.text "seo_keywords"
    t.string "spotify_url"
    t.string "title", null: false
    t.string "twitter_url"
    t.datetime "updated_at", null: false
    t.string "youtube_url"
    t.string "podcast_guid", null: false
  end

  create_table "users", force: :cascade do |t|
    t.boolean "admin"
    t.datetime "created_at", null: false
    t.string "email", default: "", null: false
    t.string "first_name"
    t.string "last_name"
    t.string "password_digest", default: "", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "api_tokens", "users", name: "api_tokens_user_id_fk", on_delete: :cascade
  add_foreign_key "events", "episodes"

  create_view "episode_current_statistics", sql_definition: <<-SQL
      SELECT e.id AS episode_id,
      e.number,
      e.title,
      e.published_on,
      to_char((e.published_on)::timestamp with time zone, 'day'::text) AS day,
      (date_part('week'::text, e.published_on))::integer AS week,
      (date_part('year'::text, e.published_on))::integer AS year,
      count(
          CASE
              WHEN ((e.published_on <= (now() - 'PT12H'::interval)) AND (ev.created_at >= (now() - 'PT12H'::interval))) THEN 1
              ELSE NULL::integer
          END) AS a12h,
      count(
          CASE
              WHEN ((e.published_on <= (CURRENT_DATE - 'P1D'::interval)) AND (ev.created_at >= (CURRENT_DATE - 'P1D'::interval))) THEN 1
              ELSE NULL::integer
          END) AS a1d,
      count(
          CASE
              WHEN ((e.published_on <= (CURRENT_DATE - 'P3D'::interval)) AND (ev.created_at >= (CURRENT_DATE - 'P3D'::interval))) THEN 1
              ELSE NULL::integer
          END) AS a3d,
      count(
          CASE
              WHEN ((e.published_on <= (CURRENT_DATE - 'P7D'::interval)) AND (ev.created_at >= (CURRENT_DATE - 'P7D'::interval))) THEN 1
              ELSE NULL::integer
          END) AS a7d,
      count(
          CASE
              WHEN ((e.published_on <= (CURRENT_DATE - 'P14D'::interval)) AND (ev.created_at >= (CURRENT_DATE - 'P14D'::interval))) THEN 1
              ELSE NULL::integer
          END) AS a14d,
      count(
          CASE
              WHEN ((e.published_on <= (CURRENT_DATE - 'P30D'::interval)) AND (ev.created_at >= (CURRENT_DATE - 'P30D'::interval))) THEN 1
              ELSE NULL::integer
          END) AS a30d,
      count(
          CASE
              WHEN ((e.published_on <= (CURRENT_DATE - 'P60D'::interval)) AND (ev.created_at >= (CURRENT_DATE - 'P60D'::interval))) THEN 1
              ELSE NULL::integer
          END) AS a60d,
      count(
          CASE
              WHEN ((e.published_on <= (CURRENT_DATE - 'P3M'::interval)) AND (ev.created_at >= (CURRENT_DATE - 'P3M'::interval))) THEN 1
              ELSE NULL::integer
          END) AS a3m,
      count(
          CASE
              WHEN ((e.published_on <= (CURRENT_DATE - 'P6M'::interval)) AND (ev.created_at >= (CURRENT_DATE - 'P6M'::interval))) THEN 1
              ELSE NULL::integer
          END) AS a6m,
      count(
          CASE
              WHEN ((e.published_on <= (CURRENT_DATE - 'P1Y'::interval)) AND (ev.created_at >= (CURRENT_DATE - 'P1Y'::interval))) THEN 1
              ELSE NULL::integer
          END) AS a12m,
      count(
          CASE
              WHEN ((e.published_on <= (CURRENT_DATE - 'P1Y6M'::interval)) AND (ev.created_at >= (CURRENT_DATE - 'P1Y6M'::interval))) THEN 1
              ELSE NULL::integer
          END) AS a18m,
      count(
          CASE
              WHEN ((e.published_on <= (CURRENT_DATE - 'P2Y'::interval)) AND (ev.created_at >= (CURRENT_DATE - 'P2Y'::interval))) THEN 1
              ELSE NULL::integer
          END) AS a24m,
      count(ev.id) AS cnt
     FROM (episodes e
       LEFT JOIN events ev ON (((e.id = ev.episode_id) AND ((ev.data ->> 'client_bot'::text) IS DISTINCT FROM 'true'::text))))
    GROUP BY e.id
    ORDER BY (count(
          CASE
              WHEN ((e.published_on <= (CURRENT_DATE - 'P1D'::interval)) AND (ev.created_at >= (CURRENT_DATE - 'P1D'::interval))) THEN 1
              ELSE NULL::integer
          END)) DESC;
  SQL
  create_view "episode_statistics", sql_definition: <<-SQL
      SELECT e.id AS episode_id,
      e.number,
      e.title,
      e.published_on,
      to_char((e.published_on)::timestamp with time zone, 'day'::text) AS day,
      (date_part('week'::text, e.published_on))::integer AS week,
      (date_part('year'::text, e.published_on))::integer AS year,
      count(
          CASE
              WHEN (ev.created_at <= (e.published_on + 'PT12H'::interval)) THEN 1
              ELSE NULL::integer
          END) AS a12h,
      count(
          CASE
              WHEN (ev.created_at <= (e.published_on + 'P1D'::interval)) THEN 1
              ELSE NULL::integer
          END) AS a1d,
      count(
          CASE
              WHEN (ev.created_at <= (e.published_on + 'P3D'::interval)) THEN 1
              ELSE NULL::integer
          END) AS a3d,
      count(
          CASE
              WHEN (ev.created_at <= (e.published_on + 'P7D'::interval)) THEN 1
              ELSE NULL::integer
          END) AS a7d,
      count(
          CASE
              WHEN (ev.created_at <= (e.published_on + 'P14D'::interval)) THEN 1
              ELSE NULL::integer
          END) AS a14d,
      count(
          CASE
              WHEN (ev.created_at <= (e.published_on + 'P30D'::interval)) THEN 1
              ELSE NULL::integer
          END) AS a30d,
      count(
          CASE
              WHEN (ev.created_at <= (e.published_on + 'P60D'::interval)) THEN 1
              ELSE NULL::integer
          END) AS a60d,
      count(
          CASE
              WHEN (ev.created_at <= (e.published_on + 'P3M'::interval)) THEN 1
              ELSE NULL::integer
          END) AS a3m,
      count(
          CASE
              WHEN (ev.created_at <= (e.published_on + 'P6M'::interval)) THEN 1
              ELSE NULL::integer
          END) AS a6m,
      count(
          CASE
              WHEN (ev.created_at <= (e.published_on + 'P1Y'::interval)) THEN 1
              ELSE NULL::integer
          END) AS a12m,
      count(
          CASE
              WHEN (ev.created_at <= (e.published_on + 'P1Y6M'::interval)) THEN 1
              ELSE NULL::integer
          END) AS a18m,
      count(
          CASE
              WHEN (ev.created_at <= (e.published_on + 'P2Y'::interval)) THEN 1
              ELSE NULL::integer
          END) AS a24m,
      count(ev.id) AS cnt
     FROM (episodes e
       LEFT JOIN events ev ON (((e.id = ev.episode_id) AND ((ev.data ->> 'client_bot'::text) IS DISTINCT FROM 'true'::text))))
    WHERE (e.published_on >= ( SELECT events.created_at
             FROM events
            ORDER BY events.created_at
           LIMIT 1))
    GROUP BY e.id
    ORDER BY (count(
          CASE
              WHEN (ev.created_at <= (e.published_on + 'P1D'::interval)) THEN 1
              ELSE NULL::integer
          END)) DESC;
  SQL
end
