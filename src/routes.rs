

use axum::{
    Router,
    routing::{get, post, delete, put, patch}
};
use axum::extract::State;
use tower::ServiceBuilder;
use tower_http::{cors::CorsLayer, trace::TraceLayer};
use crate::AppState;
use crate::handlers::auth::AuthHandlers;

pub fn create_routes(state: AppState, cors: CorsLayer) -> Router {
    Router::new()
        .route("/health", get(health_check()))
        .nest("/api/v1", api_routes(state.clone()))
        .with_state(state)
        .layer(
            ServiceBuilder::new()
                .layer(TraceLayer::new_for_http())
                .layer(cors)
        )
}




fn api_routes(state: AppState) -> Router<AppState> {
    Router::new()
        .nest("/auth",auth_routes(state.clone()))
        // .nest("/courses", courses(state.clone()))
        // .nest("/enrollments", enrollments(state.clone()))

}


fn auth_routes(state: AppState) -> Router<AppState> {
    Router::new()
        .route("/login", post(AuthHandlers::login))
        .route("/refresh", patch(AuthHandlers::refresh_token))
}
//
// fn courses(state: AppState) -> Router<AppState> {
//
// }
//
// fn enrollments(state: AppState)-> Router<AppState>{
//
// }
//
// fn meetings(state: AppState)-> Router<AppState> {
//
// }
// fn course_materials(state: AppState) -> Router<AppState>{
//
// }

fn health_check() -> &'static str {
    "OK"
}