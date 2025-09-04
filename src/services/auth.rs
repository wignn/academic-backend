use crate::database::Database;
use crate::errors::{AppError, AppResult};
use crate::models::user::{AuthResponse, LoginRequest, User};
use crate::utils::jwt::JwtService;
use crate::utils::password::PasswordService;
use sqlx::Row;
use sqlx::postgres::PgRow;
use uuid::Uuid;

pub struct AuthService {
    db: Database,
    jwt_service: JwtService,
}

impl AuthService {
    pub fn new(db: Database, jwt_service: JwtService) -> Self {
        Self { db, jwt_service }
    }

    pub async fn login(&self, request: LoginRequest) -> AppResult<AuthResponse> {
        let row = sqlx::query(
            r#"
        SELECT id, email, password, created_at, updated_at, role
        FROM users
        WHERE email = $1"#,
        )
        .bind(&request.email)
        .fetch_optional(&self.db.pool)
        .await?
        .ok_or_else(|| AppError::Unauthorized)?;

        let user = self.row_to_user(row)?;


        if !PasswordService::verify_password(&request.password, &user.password)? {
            return Err(AppError::Unauthorized);
        }

        let access_token =
            self.jwt_service
                .generate_access_token(user.id, &user.email, user.role.clone())?;

        let refresh_token =
            self.jwt_service
                .generate_refresh_token(user.id, &user.email, user.role.clone())?;

        Ok(AuthResponse {
            user: user.into(),
            access_token,
            refresh_token,
        })
    }

    pub async fn refresh_token(&self, refresh_token: &str) -> AppResult<AuthResponse> {
        let claims = self.jwt_service.verify_refresh_token(refresh_token)?;
        let user_id = Uuid::parse_str(&claims.sub).map_err(|_| AppError::Unauthorized)?;

        let row = sqlx::query(
            r#"
        SELECT id, email, password, created_at, updated_at, role
        FROM users
        WHERE email = $1
        "#,
        )
        .bind(user_id)
        .fetch_optional(&self.db.pool)
        .await?
        .ok_or_else(|| AppError::Unauthorized)?;

        let user = self.row_to_user(row)?;

        let access_token =
            self.jwt_service
                .generate_access_token(user_id, &user.email, user.role.clone())?;

        let new_refresh_token =
            self.jwt_service
                .generate_refresh_token(user_id, &user.email, user.role.clone())?;

        Ok(AuthResponse {
            user: user.into(),
            access_token,
            refresh_token: new_refresh_token,
        })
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
