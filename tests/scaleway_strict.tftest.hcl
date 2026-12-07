# Run with `tofu init && tofu test`.

override_data {
  target = data.git_remotes.current
  values = {
    remotes = {
      origin = {
        # iac_git_url=<domain>/<path>: 109 characters
        urls = ["git@git.fr.clara.net:claranet/projects/cloud/scaleway/organizations/scaleway-organizations-management.git"]
      }
    }
  }
}

run "sets_iac_git_url_per_profile" {
  command = plan

  variables {
    environment        = "prod"
    custom_iac_git_url = "short"
  }

  assert {
    condition     = contains(output.default_tags_list, "iac_git_url=short")
    error_message = "default_tags_list must keep iac_git_url."
  }

  assert {
    condition     = !contains(output.scaleway_strict_tags.iam, "iac_git_url=short") && !contains(output.scaleway_strict_tags.mongodb, "iac_git_url=short")
    error_message = "iam and mongodb must never set iac_git_url, even when it is valid."
  }

  assert {
    condition     = contains(output.scaleway_strict_tags.key_manager, "iac_git_url=short") && contains(output.scaleway_strict_tags.secret_manager, "iac_git_url=short")
    error_message = "key_manager and secret_manager must keep a valid iac_git_url."
  }
}

run "keeps_policy_tags_first" {
  command = plan

  variables {
    environment = "prod"
    stack       = "customers"
  }

  # iac_base_path depends on where the repository is checked out
  assert {
    condition = alltrue([
      for profile, tags in output.scaleway_strict_tags :
      [for t in tags : t if !startswith(t, "iac_base_path=")] == [
        # deployed_by is "opentofu" with OpenTofu, "terraform" with Terraform
        "deployed_by=${output.default_tags.deployed_by}", "env=prod", "managed_by=claranet", "supervised_by=claranet",
        "stack=customers", "claranet_monitored=true",
      ]
    ])
    error_message = "Every profile must keep the valid tags, the mandatory ones first, without the 109 characters iac_git_url."
  }
}

run "applies_each_profile_charset" {
  command = plan

  variables {
    environment            = "prod"
    owner                  = "Team A/B+ops@claranet"
    stack                  = "network:fr-par"
    synapps_project_id     = "PRJ,XXXXXX"
    application_stack_name = "web_site-1"
  }

  assert {
    condition = (
      contains(output.scaleway_strict_tags.iam, "owner=Team A/B+ops@claranet") &&
      contains(output.scaleway_strict_tags.secret_manager, "owner=Team A/B+ops@claranet") &&
      !contains(output.scaleway_strict_tags.mongodb, "owner=Team A/B+ops@claranet")
    )
    error_message = "Space, '/', '+' and '@' must be kept on iam and secret_manager, and dropped on mongodb."
  }

  assert {
    condition = (
      !contains(output.scaleway_strict_tags.iam, "stack=network:fr-par") &&
      !contains(output.scaleway_strict_tags.mongodb, "stack=network:fr-par") &&
      contains(output.scaleway_strict_tags.key_manager, "stack=network:fr-par") &&
      contains(output.scaleway_strict_tags.secret_manager, "stack=network:fr-par")
    )
    error_message = "':' must be dropped on iam and mongodb, and kept on key_manager and secret_manager."
  }

  assert {
    condition     = alltrue([for profile, tags in output.scaleway_strict_tags : !contains(tags, "claranet_project_id=PRJ,XXXXXX")])
    error_message = "',' must be dropped on every profile."
  }

  assert {
    condition     = alltrue([for profile, tags in output.scaleway_strict_tags : contains(tags, "application_stack_name=web_site-1")])
    error_message = "'_' and '-' must be kept on every profile."
  }
}

run "applies_iam_length" {
  command = plan

  variables {
    environment = "prod"
    # owner= (6) + 64 = 70 characters, stack= (6) + 65 = 71 characters
    owner = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    stack = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
  }

  assert {
    condition     = contains(output.scaleway_strict_tags.iam, "owner=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa") && !contains(output.scaleway_strict_tags.iam, "stack=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa")
    error_message = "iam must keep a 70 characters tag and drop a 71 characters one."
  }

  assert {
    condition     = contains(output.scaleway_strict_tags.secret_manager, "stack=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa")
    error_message = "secret_manager must keep a 71 characters tag."
  }
}

run "applies_secret_key_length" {
  command = plan

  variables {
    environment = "prod"
    # owner= (6) + 94 = 100 characters, stack= (6) + 95 = 101 characters
    owner = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    stack = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
  }

  assert {
    condition = alltrue([
      for profile in ["key_manager", "secret_manager"] :
      contains(output.scaleway_strict_tags[profile], "owner=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa") && !contains(output.scaleway_strict_tags[profile], "stack=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa")
    ])
    error_message = "key_manager and secret_manager must keep a 100 characters tag and drop a 101 characters one."
  }

  assert {
    condition     = contains(output.scaleway_strict_tags.mongodb, "stack=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa")
    error_message = "mongodb must keep a 101 characters tag."
  }
}

run "applies_mongodb_length" {
  command = plan

  variables {
    environment = "prod"
    # owner= (6) + 249 = 255 characters, stack= (6) + 250 = 256 characters
    owner = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    stack = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
  }

  assert {
    condition     = contains(output.scaleway_strict_tags.mongodb, "owner=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa") && !contains(output.scaleway_strict_tags.mongodb, "stack=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa")
    error_message = "mongodb must keep a 255 characters tag and drop a 256 characters one."
  }
}

run "applies_max_tags" {
  command = plan

  variables {
    environment            = "prod"
    custom_iac_git_url     = "short"
    stack                  = "network"
    synapps_project_id     = "PRJ-XXXXXX"
    synapps_status         = "RELEASED"
    owner                  = "claranet"
    application_stack_name = "website"
  }

  # iac_base_path depends on where the repository is checked out: it is
  # dropped from iam beyond 70 characters, and from secret_manager beyond 100.
  assert {
    condition     = length(output.default_tags_list) == 12 && length(output.scaleway_strict_tags.iam) == 10
    error_message = "iam must keep 10 tags at most."
  }

  assert {
    condition     = length("iac_base_path=${output.default_tags.iac_base_path}") > 70 || !contains(output.scaleway_strict_tags.iam, "application_stack_name=website")
    error_message = "iam must drop the tag of lowest priority."
  }

  assert {
    condition     = contains(output.scaleway_strict_tags.secret_manager, "application_stack_name=website") && contains(output.scaleway_strict_tags.mongodb, "application_stack_name=website")
    error_message = "secret_manager (60 tags) and mongodb (no count limit) must keep the tag of lowest priority."
  }

  assert {
    condition     = length("iac_base_path=${output.default_tags.iac_base_path}") > 100 || length(output.scaleway_strict_tags.secret_manager) == 12
    error_message = "secret_manager (60 tags) must keep every valid tag."
  }

  assert {
    condition = alltrue(flatten([
      for profile, tags in output.scaleway_strict_tags : [
        for t in tags : can(regex(output.scaleway_strict_tag_rules[profile].regex, t)) && length(t) <= coalesce(output.scaleway_strict_tag_rules[profile].max_length, length(t))
      ]
    ]))
    error_message = "Every tag of scaleway_strict_tags must follow the rule of its profile."
  }
}
