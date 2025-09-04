use crate::AppState;
use crate::errors::AppResult;
use crate::models::user::{LoginRequest, RefreshTokenRequest};
use crate::services::user::UserService;
use crate::utils::jwt::JwtService;
use axum::Json;
use axum::extract::State;
use serde_json::{Value, json};
use crate::services::auth::AuthService;

pub struct AuthHandlers;

impl AuthHandlers {
    pub async fn login(
        State(state): State<AppState>,
        Json(request): Json<LoginRequest>,
    ) -> AppResult<Json<Value>> {
        let jwt_service = JwtService::new(
            &state.config.jwt_secret,
            state.config.jwt_access_expires_in,
            state.config.jwt_refresh_expires_in,
        );

        let user_service = AuthService::new(state.db.clone(), jwt_service);
        let auth_response = user_service.login(request).await?;

        Ok(Json(json!({
            "message":"Login successfully",
            "data": auth_response
        })))
    }

    pub async fn refresh_token(
        State(state): State<AppState>,
        Json(request): Json<RefreshTokenRequest>
    )-> AppResult<Json<Value>> {
        let jwt_service = JwtService::new(
            &state.config.jwt_secret,
            state.config.jwt_access_expires_in,
            state.config.jwt_refresh_expires_in
        );

        let user_service = AuthService::new(state.db.clone(), jwt_service);
        let auth_response = user_service.refresh_token(&request.refresh_token).await?;
        Ok(Json(json!({
            "message":"Token refreshed successfully",
            "data": auth_response
        })))
    }
}
