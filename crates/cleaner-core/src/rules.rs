use crate::error::CleanerError;
use crate::models::{LeftoverItem, SafetyLevel};
use crate::security::{calculate_path_size, dirs_home};
use serde::{Deserialize, Serialize};
use std::path::{Path, PathBuf};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RuleApp {
    pub name: String,
    pub bundle_prefix: Option<String>,
    pub bundle_id: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RuleLeftovers {
    pub paths: Vec<String>,
    pub category: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CustomRule {
    pub app: RuleApp,
    pub leftovers: RuleLeftovers,
}

pub fn load_rule_from_file<P: AsRef<Path>>(path: P) -> Result<CustomRule, CleanerError> {
    let content = std::fs::read_to_string(path)?;
    let rule: CustomRule = toml::from_str(&content)?;
    Ok(rule)
}

pub fn load_rules_from_dir<P: AsRef<Path>>(dir: P) -> Vec<CustomRule> {
    let mut rules = Vec::new();
    let d = dir.as_ref();
    if !d.exists() {
        return rules;
    }

    if let Ok(entries) = std::fs::read_dir(d) {
        for entry in entries.filter_map(|e| e.ok()) {
            let path = entry.path();
            if path.extension().and_then(|ext| ext.to_str()) == Some("toml") {
                if let Ok(rule) = load_rule_from_file(&path) {
                    rules.push(rule);
                }
            }
        }
    }
    rules
}

pub fn expand_tilde(path: &str) -> PathBuf {
    if path.starts_with("~/") {
        if let Some(home) = dirs_home() {
            return home.join(&path[2..]);
        }
    }
    PathBuf::from(path)
}

pub fn scan_rule_leftovers(rule: &CustomRule) -> Vec<LeftoverItem> {
    let mut items = Vec::new();
    let category = rule.leftovers.category.clone().unwrap_or_else(|| "Custom Rule".to_string());

    for raw_path in &rule.leftovers.paths {
        let expanded = expand_tilde(raw_path);
        if expanded.exists() {
            let size = calculate_path_size(&expanded);
            if size > 0 {
                items.push(LeftoverItem {
                    path: expanded.to_string_lossy().to_string(),
                    size_bytes: size,
                    category: category.clone(),
                });
            }
        }
    }

    items
}
