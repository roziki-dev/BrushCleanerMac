use crate::error::CleanerError;
use plist::Value;
use serde::{Deserialize, Serialize};
use std::path::Path;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AppBundleInfo {
    pub name: String,
    pub bundle_id: String,
    pub version: Option<String>,
    pub icon_path: Option<String>,
    pub app_path: String,
    pub is_protected: bool,
}

pub fn parse_app_bundle<P: AsRef<Path>>(app_path: P) -> Result<AppBundleInfo, CleanerError> {
    let p = app_path.as_ref();
    let plist_path = p.join("Contents").join("Info.plist");

    if !plist_path.exists() {
        return Err(CleanerError::InvalidPath(format!(
            "Info.plist not found at {:?}",
            plist_path
        )));
    }

    let plist_val = Value::from_file(&plist_path)?;
    let dict = plist_val.into_dictionary().ok_or_else(|| {
        CleanerError::Generic("Info.plist is not a valid dictionary".into())
    })?;

    let bundle_id = dict
        .get("CFBundleIdentifier")
        .and_then(|v| v.as_string())
        .unwrap_or("")
        .to_string();

    let display_name = dict
        .get("CFBundleDisplayName")
        .and_then(|v| v.as_string())
        .map(|s| s.to_string());

    let bundle_name = dict
        .get("CFBundleName")
        .and_then(|v| v.as_string())
        .map(|s| s.to_string());

    let file_stem = p
        .file_stem()
        .and_then(|s| s.to_str())
        .unwrap_or("Unknown")
        .to_string();

    let name = display_name
        .or(bundle_name)
        .unwrap_or(file_stem);

    let version = dict
        .get("CFBundleShortVersionString")
        .or_else(|| dict.get("CFBundleVersion"))
        .and_then(|v| v.as_string())
        .map(|s| s.to_string());

    let icon_file = dict
        .get("CFBundleIconFile")
        .and_then(|v| v.as_string())
        .map(|s| s.to_string());

    let icon_path = resolve_app_icon(p, icon_file);

    let app_path_str = p.to_string_lossy().to_string();
    let is_protected = app_path_str.starts_with("/System/")
        || bundle_id.to_lowercase().starts_with("com.apple.")
        || name == "BrushCleanerMac";

    Ok(AppBundleInfo {
        name,
        bundle_id,
        version,
        icon_path,
        app_path: app_path_str,
        is_protected,
    })
}

fn resolve_app_icon(app_path: &Path, icon_file: Option<String>) -> Option<String> {
    let resources = app_path.join("Contents").join("Resources");
    if !resources.exists() {
        return None;
    }

    if let Some(ref icon_name) = icon_file {
        let direct = resources.join(icon_name);
        if direct.exists() {
            return Some(direct.to_string_lossy().to_string());
        }
        let with_icns = resources.join(format!("{}.icns", icon_name));
        if with_icns.exists() {
            return Some(with_icns.to_string_lossy().to_string());
        }
    }

    // Fallback: look for any .icns file in Resources
    if let Ok(entries) = std::fs::read_dir(resources) {
        for entry in entries.filter_map(|e| e.ok()) {
            let path = entry.path();
            if path.extension().and_then(|e| e.to_str()) == Some("icns") {
                return Some(path.to_string_lossy().to_string());
            }
        }
    }

    None
}
