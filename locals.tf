locals {
  url_regex = "(?P<protocol>https?:\\/\\/|git@)(?P<auth>[-a-zA-Z0-9_]+:[-a-zA-Z0-9%._\\+~#=]+@)?(?P<domain>[-a-zA-Z0-9._]{1,256}\\.[a-zA-Z0-9()]{1,6})[:/](?P<path>[-a-zA-Z0-9()@:%_\\+~#?&//=]*)(?P<suffix>\\.git)?"

  git_remotes_urls = try(data.git_remotes.current.remotes[var.git_remote_name].urls, [])
  iac_git_url = var.custom_iac_git_url != null ? var.custom_iac_git_url : join(
    ",",
    [
      for url in local.git_remotes_urls :
      format("%s/%s", regex(local.url_regex, url)["domain"], regex(local.url_regex, url)["path"])
    ]
  )

  git_paths = compact([
    for relpath in [".", "..", "../..", "../../..", "../../../..", "../../../../..", "../../../../../..", "../../../../../../..", "../../../../../../../..", "../../../../../../../../.."] :
    try(fileexists(format("%s/%s/.git/HEAD", path.root, relpath)), false) ? format("%s/%s", path.root, relpath) : null
  ])

  git_path = abspath(local.git_paths[0])

  // coalesce() is used to avoid an empty string when the current path is the
  // Git root path. Terraform plan with AWS provider default_tags and empty
  // string returns "known after apply".
  // Linked to: https://github.com/hashicorp/terraform-provider-aws/issues/18311
  iac_base_path = trimprefix(
    coalesce(
      trimprefix(
        abspath(path.root),
        local.git_path,
      ),
      "."
    ),
    "/",
  )

  generated_tags = {
    application_stack_name = var.application_stack_name
    claranet_monitored     = var.monitored_by_claranet ? "true" : null
    claranet_project_id    = var.synapps_project_id
    claranet_status        = var.synapps_status
    deployed_by            = var.deployed_by
    env                    = var.environment
    iac_base_path          = local.iac_base_path
    iac_git_url            = local.iac_git_url
    managed_by             = var.managed_by
    owner                  = var.owner
    stack                  = var.stack
    supervised_by          = var.supervised_by
  }

  compacted_tags = {
    for k, v in local.generated_tags : k => v if v != null && v != ""
  }

  compacted_tags_list = [
    for k, v in local.compacted_tags : "${k}=${v}"
  ]

  # Tag rules of the Scaleway products stricter than the others, one profile
  # per product, from the API answers (the specifications publish few of
  # them). max_tags and max_length are null when no limit was found.
  scaleway_secret_key_tag_rule = {
    regex      = "^[a-zA-Z0-9._\\-/=+@: ]+$"
    max_tags   = 60
    max_length = 100
  }
  scaleway_strict_tag_rules = {
    # IAM applications, groups, policies and users.
    iam = {
      regex      = "^[a-zA-Z0-9._\\-/=+@ ]+$"
      max_tags   = 10
      max_length = 70
    }
    # Managed MongoDB instances, on create (the update accepts any character).
    # No count limit found up to 101 tags.
    mongodb = {
      regex      = "^[0-9A-Za-z_\\-=]+$"
      max_tags   = null
      max_length = 255
    }
    key_manager    = local.scaleway_secret_key_tag_rule
    secret_manager = local.scaleway_secret_key_tag_rule
  }

  # iac_git_url is not set on these profiles: its reference form is longer
  # than 70 characters for most repositories, and MongoDB refuses '.' and '/'.
  # Elsewhere it is kept when the profile accepts it.
  scaleway_strict_profiles_without_iac_git_url = ["iam", "mongodb"]

  # Kept first when a profile limits the number of tags: the mandatory tags of
  # the Scaleway Tagging Policy, then the others.
  scaleway_strict_tag_keys = [
    "deployed_by", "env", "managed_by", "supervised_by", "iac_base_path", "iac_git_url",
    "claranet_project_id", "stack", "claranet_monitored", "claranet_status", "owner", "application_stack_name",
  ]

  scaleway_strict_candidate_tags = [
    for k in concat(local.scaleway_strict_tag_keys, sort(setsubtract(keys(local.compacted_tags), local.scaleway_strict_tag_keys))) :
    { key = k, tag = "${k}=${local.compacted_tags[k]}" } if contains(keys(local.compacted_tags), k)
  ]

  scaleway_strict_valid_tags = {
    for profile, rule in local.scaleway_strict_tag_rules : profile => [
      for c in local.scaleway_strict_candidate_tags : c.tag
      if !(c.key == "iac_git_url" && contains(local.scaleway_strict_profiles_without_iac_git_url, profile)) &&
      can(regex(rule.regex, c.tag)) && (rule.max_length == null || length(c.tag) <= coalesce(rule.max_length, 0))
    ]
  }

  scaleway_strict_tags = {
    for profile, tags in local.scaleway_strict_valid_tags : profile => (
      local.scaleway_strict_tag_rules[profile].max_tags == null ? tags :
      slice(tags, 0, min(coalesce(local.scaleway_strict_tag_rules[profile].max_tags, 0), length(tags)))
    )
  }
}
