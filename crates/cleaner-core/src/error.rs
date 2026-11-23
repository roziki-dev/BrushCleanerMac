use thiserror::Error;

#[derive(Error, Debug)]
pub enum CleanerError {
    #[error("I/O error: {0}")]
    Io(#[from] std::io::Error),

    #[error("Trash operation failed: {0}")]
    Trash(String),

    #[error("Plist parse error: {0}")]
    Plist(#[from] plist::Error),

    #[error("Rule parse error: {0}")]
    Rule(#[from] toml::de::Error),

    #[error("Watcher error: {0}")]
    Watcher(#[from] notify::Error),

    #[error("Invalid path: {0}")]
    InvalidPath(String),

    #[error("Operation cancelled or failed: {0}")]
    Generic(String),
}
