use crate::database::Database;
use crate::errors::{AppError, AppResult};
use crate::models::user::{AuthResponse, LoginRequest, User};
use crate::utils::jwt::JwtService;
use crate::utils::password::PasswordService;
use sqlx::Row;
use sqlx::postgres::PgRow;

pub struct UserService {
    db: Database,
    jwt_service: JwtService,
}

impl UserService {
    pub fn new(db: Database, jwt_service: JwtService) -> Self {
        Self { db, jwt_service }
    }

    fn row_to_user(&self, row: PgRow) -> Result<User, sqlx::Error> {
        Ok(User {
            id: row.get("id"),
            email: row.get("email"),
            password: row.get("password"),
            role: row.get("role"),
            created_at: row.get("created_at"),
            updated_at: row.get("updated_at"),
        })
    }
}
