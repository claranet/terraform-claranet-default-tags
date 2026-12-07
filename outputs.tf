output "default_tags" {
  value       = local.compacted_tags
  description = "Generated default tags."
}

output "default_tags_list" {
  value       = local.compacted_tags_list
  description = "Generated default tags as a list of `key=value` strings."
}

output "scaleway_strict_tags" {
  value       = local.scaleway_strict_tags
  description = "Generated default tags as lists of `key=value` strings, one per strict Scaleway profile (`iam`, `key_manager`, `mongodb`, `secret_manager`): the tags the profile rejects are dropped, `iac_git_url` is not set on `iam` and `mongodb`, and when the profile limits the number of tags, the mandatory tags of the Scaleway Tagging Policy are kept first."
}

output "scaleway_strict_tag_rules" {
  value       = local.scaleway_strict_tag_rules
  description = "Tag rules of each strict Scaleway profile: `regex` matches one `key=value` tag, `max_tags` and `max_length` are the maximum number of tags per resource and of characters per tag, `null` when unknown. Use them to check the tags added to `scaleway_strict_tags`."
}
