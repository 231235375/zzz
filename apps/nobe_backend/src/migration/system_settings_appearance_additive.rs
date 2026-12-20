use sea_orm_migration::{
    prelude::*,
    sea_orm::{ActiveValue, ColumnTrait, EntityTrait, QueryFilter, Schema},
    seaql_migrations,
};
use std::time::{SystemTime, UNIX_EPOCH};

const VERSION: &str = "m20261220_000001_system_settings_appearance";
const MIGRATION_TABLE: &str = "seaql_migrations";

pub async fn apply(manager: &SchemaManager<'_>) -> Result<(), DbErr> {
    if marker_exists(manager).await? {
        return Ok(());
    }
    for sql in [
        "ALTER TABLE system_settings ADD COLUMN IF NOT EXISTS theme_primary_color VARCHAR(32) NOT NULL DEFAULT 'default'",
        "ALTER TABLE system_settings ADD COLUMN IF NOT EXISTS theme_font_family VARCHAR(64) NOT NULL DEFAULT 'Public Sans Variable'",
        "ALTER TABLE system_settings ADD COLUMN IF NOT EXISTS theme_font_size BIGINT NOT NULL DEFAULT 16",
    ] {
        manager.get_connection().execute_unprepared(sql).await?;
    }
    if !manager.has_table(MIGRATION_TABLE).await? {
        let schema = Schema::new(manager.get_database_backend());
        let mut statement = schema.create_table_from_entity(seaql_migrations::Entity);
        statement.if_not_exists();
        manager.create_table(statement).await?;
    }
    seaql_migrations::Entity::insert(seaql_migrations::ActiveModel {
        version: ActiveValue::Set(VERSION.to_owned()),
        applied_at: ActiveValue::Set(
            SystemTime::now()
                .duration_since(UNIX_EPOCH)
                .map_err(|e| DbErr::Migration(e.to_string()))?
                .as_secs() as i64,
        ),
    })
    .exec(manager.get_connection())
    .await?;
    Ok(())
}

async fn marker_exists(manager: &SchemaManager<'_>) -> Result<bool, DbErr> {
    if !manager.has_table(MIGRATION_TABLE).await? {
        return Ok(false);
    }
    Ok(seaql_migrations::Entity::find()
        .filter(seaql_migrations::Column::Version.eq(VERSION))
        .one(manager.get_connection())
        .await?
        .is_some())
}
