# ☁️ Azure **Stream Analytics JavaScript UDF** Terraform Module

> One JavaScript user-defined function on a Stream Analytics job — a scalar routine the job's query calls on
> each row — targeting `hashicorp/azurerm ~> 4.0`.

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12.0-7B42BC?logo=terraform&logoColor=white)](https://developer.hashicorp.com/terraform)
[![azurerm](https://img.shields.io/badge/azurerm-~%3E%204.0-0078D4?logo=microsoftazure&logoColor=white)](https://registry.terraform.io/providers/hashicorp/azurerm/latest)
[![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)](#)
[![Type](https://img.shields.io/badge/type-standalone-8957E5)](#)
[![Resources](https://img.shields.io/badge/resources-1-2E7D32)](#)
[![Caveat](https://img.shields.io/badge/caveat-script%20is%20never%20compiled-B45309)](#)

---

## 🧩 Overview

- 🧮 Declares one **scalar** JavaScript function the job's query can call on each row.
- 🔤 Emits the function's **signature in order** — the order is the positional argument contract, and
  reordering it silently rebinds the query's arguments.
- 🪞 Names the two ways this resource differs from its **aggregate twin**: this one takes the job as a
  **name plus a resource group**, and validates `name` far more **loosely**.
- 🔐 Emits the script's **length and hash, never the body** — the provider does not mark it sensitive.
- 🚧 States plainly that **nothing compiles or runs the script**, at any stage.
- 🏷️ Carries no `tags` and no `location`; the universal tail is `timeouts` only.

> 💡 **Why it matters:** the two JavaScript function resources look interchangeable and are not. A name that
> applies cleanly here is refused on the aggregate, and the job is wired a different way on each. This module
> emits what the other one needs, so a configuration managing both can be written once.

---

## ❤️ Support this project

If this module saved you time:

- ⭐ **Star the repository** — it helps other people find it.
- 💼 **Connect on LinkedIn** — [linkedin.com/in/microsoftexpert](https://linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee** — [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

---

## 🗺️ Where this fits in the family

```mermaid
flowchart TB
  RG["terraform-azurerm-resource-group"]
  JOB["terraform-azurerm-stream-analytics-job"]
  THIS["terraform-azurerm-stream-analytics-function-javascript-udf"]
  UDA["terraform-azurerm-stream-analytics-function-javascript-uda"]
  QUERY["the job's transformation query, which calls it BY NAME"]

  RG -->|"name"| JOB
  JOB -->|"name, plus the resource group separately"| THIS
  JOB -->|"id, a single Resource ID instead"| UDA
  THIS -.->|"reconstructs the job id the aggregate wants"| UDA
  THIS -.->|"is called from, but does not manage"| QUERY

  classDef me fill:#0078D4,stroke:#004578,stroke-width:2px,color:#ffffff
  classDef target fill:#004578,stroke:#00243d,stroke-width:2px,color:#ffffff
  classDef sib fill:#eef3f8,stroke:#9db4c9,color:#1a2733

  class THIS me
  class JOB target
  class RG,UDA,QUERY sib
```

The two dotted edges are the point. This module reconstructs the job Resource ID that the **aggregate**
resource takes as its argument — and the **transformation query**, which is where the function is actually
called from, lives on the job and is not managed here at all.

---

## 🧬 What this module builds

```mermaid
flowchart TB
  NAME["name, non-empty only -- looser than the aggregate"]
  JOBN["stream_analytics_job_name"]
  RGN["resource_group_name"]
  IN["input, an ORDERED list, at least one"]
  OUT["output, exactly one type"]
  SCRIPT["script, stored never compiled"]
  THIS["azurerm_stream_analytics_function_javascript_udf.this"]
  OID["id"]
  OSIG["input_types in order, output_type"]
  OJOB["stream_analytics_job_id, what the aggregate twin wants"]
  OHASH["script_sha256 and script_length, never the body"]

  NAME --> THIS
  JOBN --> THIS
  RGN --> THIS
  IN --> THIS
  OUT --> THIS
  SCRIPT --> THIS
  THIS --> OID
  THIS --> OSIG
  THIS --> OJOB
  THIS --> OHASH

  classDef me fill:#0078D4,stroke:#004578,stroke-width:2px,color:#ffffff
  classDef target fill:#004578,stroke:#00243d,stroke-width:2px,color:#ffffff
  classDef sib fill:#eef3f8,stroke:#9db4c9,color:#1a2733

  class THIS me
  class OID target
  class NAME,JOBN,RGN,IN,OUT,SCRIPT,OSIG,OJOB,OHASH sib
```

**Resource inventory**

| Resource | Count | Notes |
|---|---|---|
| `azurerm_stream_analytics_function_javascript_udf` | 1 (`this`) | one scalar function on one job |

```
/subscriptions/SUB/resourceGroups/RG/providers/Microsoft.StreamAnalytics/streamingJobs/JOB/functions/NAME
```

---

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| `hashicorp/azurerm` | `~> 4.0` |
| Provider block | **None in this module** — the caller configures the provider, its authentication, and the mandatory `features {}` block |
| Resources created | 1 |

**Schema notes that bite**

- 🔴 **`name` is checked only for being non-empty here**, while the **aggregate twin** enforces
  `^[a-zA-Z0-9-]{3,63}$`. `my_udf`, `ab` and `my.udf` are all accepted here and **refused there** — verified
  by comparing both validators.
- 🔴 **The job is named as a name plus a resource group**, while the aggregate takes a single Resource ID.
  Both compose the same Function Resource ID; neither accepts the other's shape.
- 🔴 **Nothing compiles, parses or runs the script.** A syntax error, a wrong parameter count and a function
  that throws on every row all apply cleanly and in the usual time.
- 🔴 **Nothing verifies that the job exists.** The Function ID is composed from the resource group, the job
  name and the function name without reading the job first, so a wrong resource group produces a well-formed
  ID pointing at nothing — and the apply fails naming the *function*.
- 🔴 **The script is not marked sensitive**, so anything embedded in it is in plan output and in state in
  clear.
- ⚠️ **`input` requires at least one block**, and the provider reports its absence as a bare minimum-items
  error rather than a helpful one.
- ⚠️ **Input order is the positional argument contract.** Reordering the list silently changes which query
  argument lands in which JavaScript parameter.
- ⚠️ **The script has no difference suppressor** — the provider's own source carries an unresolved note about
  adding one for JavaScript — so reindenting the body produces a diff and no service-side change.
- ⚠️ **`resource_group_name` gets its force-new from a shared schema helper**, so searching the resource file
  alone under-reports the force-new set by one of three.
- **The seven types** are `any`, `array`, `bigint`, `datetime`, `float`, `nvarchar(max)`, `record` — the same
  seven the aggregate accepts.
- **Force-new:** `name`, `stream_analytics_job_name`, `resource_group_name`. The signature and script update
  in place.

---

## 🔑 Required Azure RBAC Roles / Permissions

Least-privilege, at the smallest scope that works:

- **`Microsoft.StreamAnalytics/streamingJobs/functions/write`**, **`.../read`** and **`.../delete`** on the
  target job. A custom role scoped to the job is enough; **Contributor** on the job, or on its resource
  group, covers this more broadly than necessary.

> ⚠️ **Write access here is the ability to change what the job computes.** The script runs inside the
> streaming pipeline, and a plan shows a string.

> ℹ️ **Plan access is not credential access** — provided the script carries no credential. The provider does
> not mark it sensitive.

---

## Azure Prerequisites

- An existing **Stream Analytics job**, in the resource group named here.
- A **transformation query on that job that calls this function**, or it computes nothing. That query lives
  on the job resource and is not managed by this module.
- The caller configures `provider "azurerm" { features {} }`, authentication and subscription.

---

## 📁 Module Structure

```
terraform-azurerm-stream-analytics-function-javascript-udf/
├── providers.tf     # required_version + pinned azurerm; no provider block
├── variables.tf     # 7 inputs, 14 validations, the twin's differences documented inline
├── main.tf          # the single keystone `this` + a dynamic input block, output rendered statically
├── outputs.tf       # 28 outputs; the signature in order, the script's hash but never its body
├── README.md        # this file
├── SCOPE.md         # the cross-module contract
├── LICENSE          # MIT
└── .gitignore
```

---

## ⚙️ Quick Start

```hcl
provider "azurerm" {
  features {}
}

module "udf_to_celsius" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-stream-analytics-function-javascript-udf.git?ref=v1.0.0"

  name                      = "udf-to-celsius"
  stream_analytics_job_name = module.job.name
  resource_group_name       = module.rg.name

  input  = [{ type = "float" }]
  output = { type = "float" }

  script = <<-JS
    function toCelsius(fahrenheit) {
      return (fahrenheit - 32) * 5 / 9;
    }
  JS
}
```

> ℹ️ The caller configures the provider, its authentication, and the mandatory `features {}` block. This
> module declares none of them.

---

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Source |
|---|---|---|
| `stream_analytics_job_name` | `string` | `terraform-azurerm-stream-analytics-job` output `name` |
| `resource_group_name` | `string` | `terraform-azurerm-resource-group` output `name` |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Resource ID of the function | review |
| `name` | Name the job's query must call | **the transformation query** |
| `stream_analytics_job_name` | The job it belongs to | sibling modules |
| `resource_group_name` | Resource group holding the job | sibling modules |
| `stream_analytics_job_id` | The job's Resource ID, reconstructed | **the aggregate twin** |
| `input_types` | Declared parameter types, in order | **signature review** |
| `input_count` | How many parameters | signature review |
| `configuration_parameter_positions` | Which parameters are constants | signature review |
| `takes_only_configuration_parameters` | True when nothing varies per row | **design review** |
| `output_type` | The single return type | signature review |
| `returns_a_structure` | True for `record` or `array` | query review |
| `script_length` | Characters in the script | change review |
| `script_sha256` | Fingerprint of the script | **change review** |
| `the_name_rule_is_looser_here_than_on_the_aggregate` | Constant true | **naming standards** |
| `the_aggregate_twin_names_the_job_by_id_instead` | Constant true | **design review** |
| `nothing_compiles_or_runs_the_script` | Constant true | **operational review** |
| `the_declared_types_are_a_contract_with_the_query_not_the_script` | Constant true | design rationale |
| `input_order_is_the_argument_contract` | Constant true | **change planning** |
| `script_formatting_changes_produce_a_diff` | Constant true | drift review |
| `the_script_is_not_marked_sensitive` | Constant true | **security review** |
| `nothing_verifies_that_the_job_exists` | Constant true | design rationale |
| `force_new_fields` | All three identity arguments | change planning |
| `force_new_fields_inherited_from_shared_schema_helpers` | `resource_group_name` | change planning |
| `fields_azure_returns_on_read` | Where drift is detectable | drift review |
| `create_refuses_an_existing_function` | Constant true | import review |
| `the_import_guard_can_be_disabled_by_a_provider_feature` | Constant true | design rationale |
| `delete_tolerates_a_function_that_is_already_gone` | Constant true | destroy review |
| `this_resource_supports_no_azure_resource_tags` | Constant true | tagging policy |

---

## 📚 Example Library

<details><summary><strong>1 · A one-argument scalar function</strong></summary>

```hcl
module "udf_to_celsius" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-stream-analytics-function-javascript-udf.git?ref=v1.0.0"

  name                      = "udf-to-celsius"
  stream_analytics_job_name = module.job.name
  resource_group_name       = module.rg.name

  input  = [{ type = "float" }]
  output = { type = "float" }

  script = <<-JS
    function toCelsius(fahrenheit) {
      return (fahrenheit - 32) * 5 / 9;
    }
  JS
}
```

> 💡 The function name inside the script does not have to match `name` — Stream Analytics calls the entry
> point by the resource's name and ignores the identifier in the body. Matching them is a courtesy to the
> next reader.

</details>

<details><summary><strong>2 · Several parameters — and why order is the contract</strong></summary>

```hcl
module "udf_score" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-stream-analytics-function-javascript-udf.git?ref=v1.0.0"

  name                      = "udf-score"
  stream_analytics_job_name = module.job.name
  resource_group_name       = module.rg.name

  # POSITION 0 is the reading, POSITION 1 is the threshold. Swapping these two
  # lines silently swaps what the query's arguments bind to.
  input = [
    { type = "float" },
    { type = "float", configuration_parameter = true },
  ]

  output = { type = "bigint" }

  script = <<-JS
    function score(reading, threshold) {
      return reading > threshold ? 1 : 0;
    }
  JS
}
```

> ⚠️ `input_order_is_the_argument_contract` is `true`. Stream Analytics matches arguments **positionally**,
> so reordering the list rebinds them with no error and no sign beyond the diff on the list itself. That is
> why `input` is a list rather than a set.

</details>

<details><summary><strong>3 · Configuration parameters — constants, not columns</strong></summary>

```hcl
module "udf_lookup" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-stream-analytics-function-javascript-udf.git?ref=v1.0.0"

  name                      = "udf-lookup"
  stream_analytics_job_name = module.job.name
  resource_group_name       = module.rg.name

  input = [
    { type = "nvarchar(max)" },                              # per row
    { type = "record", configuration_parameter = true },     # supplied once
  ]

  output = { type = "nvarchar(max)" }

  script = <<-JS
    function lookup(key, table) {
      return table[key] || "unknown";
    }
  JS
}
```

> 💡 `configuration_parameter_positions` reports `[1]` here. A configuration parameter is passed once from
> the query rather than per row, which is how a lookup table or a threshold gets in.

> ⚠️ If **every** parameter is a configuration parameter, `takes_only_configuration_parameters` is `true` —
> legal, but usually a per-row parameter marked wrong by mistake.

</details>

<details><summary><strong>4 · The seven types, and the three that are not there</strong></summary>

```hcl
module "udf_types" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-stream-analytics-function-javascript-udf.git?ref=v1.0.0"

  name                      = "udf-types"
  stream_analytics_job_name = module.job.name
  resource_group_name       = module.rg.name

  # any, array, bigint, datetime, float, nvarchar(max), record
  #
  # There is no "string"  -- use nvarchar(max)
  # There is no "int"     -- use bigint
  # There is no "boolean" -- use bigint
  input  = [{ type = "nvarchar(max)" }]
  output = { type = "bigint" }

  script = <<-JS
    function isEmpty(s) { return (s == null || s.length === 0) ? 1 : 0; }
  JS
}
```

> ⚠️ `"nvarchar(max)"` is written in full, with its parentheses, lower case. The module's error message
> lists all seven.

</details>

<details><summary><strong>5 · Returning a structure</strong></summary>

```hcl
module "udf_split" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-stream-analytics-function-javascript-udf.git?ref=v1.0.0"

  name                      = "udf-split"
  stream_analytics_job_name = module.job.name
  resource_group_name       = module.rg.name

  input  = [{ type = "nvarchar(max)" }]
  output = { type = "record" }

  script = <<-JS
    function split(csv) {
      var parts = csv.split(",");
      return { first: parts[0], rest: parts.slice(1).join(",") };
    }
  JS
}
```

> 💡 `returns_a_structure` is `true`. Legal and often what you want — but the query then has to unpack the
> result, and nothing here can tell you whether it does.

</details>

<details><summary><strong>6 · 🪞 The difference from the aggregate twin</strong></summary>

```hcl
# THIS resource: a job NAME and a resource group, and a loose name rule.
module "udf_to_celsius" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-stream-analytics-function-javascript-udf.git?ref=v1.0.0"

  name                      = "udf_to_celsius" # underscores are FINE here
  stream_analytics_job_name = module.job.name
  resource_group_name       = module.rg.name

  input  = [{ type = "float" }]
  output = { type = "float" }
  script = "function toCelsius(f) { return (f - 32) * 5 / 9; }"
}

# The AGGREGATE: one job ID, and letters/digits/hyphens only, 3 to 63 chars.
module "uda_weighted_avg" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-stream-analytics-function-javascript-uda.git?ref=v1.0.0"

  name                    = "uda-weighted-avg" # "uda_weighted_avg" would be REJECTED
  stream_analytics_job_id = module.udf_to_celsius.stream_analytics_job_id

  input  = [{ type = "float" }]
  output = { type = "float" }
  script = "function main() { this.init = function () {}; this.accumulate = function (v, t) {}; this.computeResult = function () { return 0; } }"
}
```

> 🔴 `the_name_rule_is_looser_here_than_on_the_aggregate` and
> `the_aggregate_twin_names_the_job_by_id_instead` are both `true`. Note the aggregate being wired from
> **this module's** `stream_analytics_job_id` output — that output exists precisely so the two shapes can be
> reconciled in one place.

> 💡 If you manage both kinds, adopt the aggregate's stricter naming rule everywhere and you will have one
> convention rather than two.

</details>

<details><summary><strong>7 · Several functions with `for_each`</strong></summary>

```hcl
locals {
  udfs = {
    "udf-to-celsius" = {
      input  = [{ type = "float" }]
      output = "float"
      script = "function toCelsius(f) { return (f - 32) * 5 / 9; }"
    }
    "udf-is-empty" = {
      input  = [{ type = "nvarchar(max)" }]
      output = "bigint"
      script = "function isEmpty(s) { return (s == null || s.length === 0) ? 1 : 0; }"
    }
  }
}

module "udfs" {
  source   = "git::https://github.com/microsoftexpert/terraform-azurerm-stream-analytics-function-javascript-udf.git?ref=v1.0.0"
  for_each = local.udfs

  name                      = each.key
  stream_analytics_job_name = module.job.name
  resource_group_name       = module.rg.name

  input  = each.value.input
  output = { type = each.value.output }
  script = each.value.script
}
```

> 💡 Key the map by the function name. `name` is force-new **and** the identifier the query calls, so a
> stable key is what keeps adding one function from re-creating — and briefly removing — the others.

</details>

<details><summary><strong>8 · Reviewing the signatures a job exposes</strong></summary>

```hcl
output "udf_signatures" {
  value = {
    for k, m in module.udfs : k => {
      arguments   = m.input_types
      returns     = m.output_type
      constants   = m.configuration_parameter_positions
      script_hash = m.script_sha256
      script_size = m.script_length
    }
  }
}
```

> 🔒 `script_sha256` and `script_length` are emitted instead of the body. The provider does not mark the
> script sensitive, so re-emitting it would copy anything embedded in it into every consuming
> configuration's state as well.

> 💡 The hash is the practical way to check that the same function is deployed identically across
> environments — but note that reformatting changes it, because the provider suppresses no differences here.

</details>

<details><summary><strong>9 · Loading the script from a file</strong></summary>

```hcl
module "udf_to_celsius" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-stream-analytics-function-javascript-udf.git?ref=v1.0.0"

  name                      = "udf-to-celsius"
  stream_analytics_job_name = module.job.name
  resource_group_name       = module.rg.name

  input  = [{ type = "float" }]
  output = { type = "float" }

  script = file("$${path.module}/scripts/to_celsius.js")
}
```

> 💡 Keeping the JavaScript in a real `.js` file means an editor and a linter can see it — which is worth
> something, given that **nothing in Terraform or Azure ever compiles it**.

> ⚠️ Run a formatter over those files deliberately, not incidentally:
> `script_formatting_changes_produce_a_diff` is `true`, so a repository-wide reformat rewrites every function
> in the job for no service-side effect.

</details>

<details><summary><strong>10 · What a bad script does — which is apply cleanly</strong></summary>

```hcl
module "udf_broken" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-stream-analytics-function-javascript-udf.git?ref=v1.0.0"

  name                      = "udf-broken"
  stream_analytics_job_name = module.job.name
  resource_group_name       = module.rg.name

  # Declares ONE parameter; the script takes TWO. Nothing notices.
  input  = [{ type = "float" }]
  output = { type = "float" }

  script = "function scale(value, factor) { return value * factor; }"
}
```

> 🔴 `nothing_compiles_or_runs_the_script` is `true`. This applies successfully, reads back cleanly, and
> fails every row once the job runs. The arity mismatch, a syntax error and a wrong return type are all
> equally invisible to Terraform.

</details>

<details><summary><strong>11 · Renaming, and what it breaks</strong></summary>

```hcl
# `name` is force-new AND the identifier the job's transformation query calls.
# Renaming is a clean replacement to Terraform and a broken reference to the
# query -- which lives on the job resource and is not managed here.
#
#   name = "udf-to-celsius-v2"   # <-- the query still says "udf-to-celsius"
#
# Create the new one alongside, update the query, then remove the old block.
```

> ⚠️ Terraform cannot see the query, so it cannot warn you. `force_new_fields` names all three arguments
> that trigger a replacement, and one of them —`resource_group_name` — gets its force-new behaviour from a
> shared schema helper rather than from this resource's own definition.

</details>

<details><summary><strong>12 · A wrong resource group fails naming the wrong thing</strong></summary>

```hcl
module "udf_to_celsius" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-stream-analytics-function-javascript-udf.git?ref=v1.0.0"

  name                      = "udf-to-celsius"
  stream_analytics_job_name = module.job.name
  resource_group_name       = "rg-the-wrong-one" # <-- accepted by every check here
  input                     = [{ type = "float" }]
  output                    = { type = "float" }
  script                    = "function toCelsius(f) { return (f - 32) * 5 / 9; }"
}
```

> ⚠️ `nothing_verifies_that_the_job_exists` is `true`. The Function ID is composed from these three strings
> without reading the job, so this produces a well-formed ID pointing at nothing — and the apply error names
> the **function**, not the resource group. Wire both values from their sibling modules and the problem
> cannot arise.

</details>

<details><summary><strong>13 · 🏗️ End-to-end composition</strong></summary>

Resource group + Stream Analytics job + a scalar function and an aggregate on it, wired from one place.

```hcl
provider "azurerm" {
  features {}
}

module "rg" {
  source   = "git::https://github.com/microsoftexpert/terraform-azurerm-resource-group.git?ref=v1.0.0"
  name     = "rg-streaming-prod"
  location = "eastus2"
}

module "job" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-stream-analytics-job.git?ref=v1.0.0"

  name                = "asa-telemetry"
  resource_group_name = module.rg.name
  location            = module.rg.location

  transformation_query = <<-SQL
    SELECT
      deviceId,
      udf-to-celsius(temperatureF) AS temperatureC,
      uda-weighted-avg(temperatureF, 2) AS weighted
    INTO [output]
    FROM [input] TIMESTAMP BY eventTime
    GROUP BY deviceId, TumblingWindow(minute, 5)
  SQL

  tags = {
    environment = "prod"
    workload    = "telemetry"
  }
}

module "udf_to_celsius" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-stream-analytics-function-javascript-udf.git?ref=v1.0.0"

  name                      = "udf-to-celsius"
  stream_analytics_job_name = module.job.name
  resource_group_name       = module.rg.name

  input  = [{ type = "float" }]
  output = { type = "float" }

  script = <<-JS
    function toCelsius(fahrenheit) {
      return (fahrenheit - 32) * 5 / 9;
    }
  JS
}

# The aggregate takes the job as a single Resource ID -- reconstructed above.
module "uda_weighted_avg" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-stream-analytics-function-javascript-uda.git?ref=v1.0.0"

  name                    = "uda-weighted-avg"
  stream_analytics_job_id = module.udf_to_celsius.stream_analytics_job_id

  input = [
    { type = "float" },
    { type = "bigint", configuration_parameter = true },
  ]
  output = { type = "float" }

  script = <<-JS
    function main() {
      this.init = function () {
        this.total = 0.0;
        this.count = 0;
      }
      this.accumulate = function (value, weight) {
        this.total += value * weight;
        this.count += weight;
      }
      this.computeResult = function () {
        return this.count === 0 ? 0.0 : this.total / this.count;
      }
    }
  JS
}

output "job_function_signatures" {
  value = {
    scalar = {
      name      = module.udf_to_celsius.name
      arguments = module.udf_to_celsius.input_types
      returns   = module.udf_to_celsius.output_type
      hash      = module.udf_to_celsius.script_sha256
    }
    aggregate = {
      name          = module.uda_weighted_avg.name
      arguments     = module.uda_weighted_avg.input_types
      returns       = module.uda_weighted_avg.output_type
      well_formed   = module.uda_weighted_avg.declares_all_three_aggregate_members
      hash          = module.uda_weighted_avg.script_sha256
    }
  }
}
```

> 🔴 The `transformation_query` on the job is what actually calls these two functions, and **neither module
> manages it**. If the names in the query and the names here drift apart, the job fails at run time and every
> plan stays clean.

> 💡 Read `well_formed` after an apply: `declares_all_three_aggregate_members` is the aggregate module's
> report that its script looks like an aggregate rather than a plain function body. It is a text search, not
> a compiler — but it is more than anything else in the pipeline does.

> ℹ️ Output names shown for sibling modules are the ones those modules emit at `v1.0.0`; align them with the
> versions you consume.

</details>

---

## 📥 Inputs

| Input | Type | Required | Default |
|---|---|---|---|
| `name` | `string` | ✅ | — |
| `stream_analytics_job_name` | `string` | ✅ | — |
| `resource_group_name` | `string` | ✅ | — |
| `input` | `list(object({ type, configuration_parameter }))` | ✅ | — (at least one) |
| `output` | `object({ type })` | ✅ | — |
| `script` | `string` | ✅ | — |
| `timeouts` | `object({ create, read, update, delete })` | — | `null` |

<details><summary><strong>Full schemas</strong></summary>

```hcl
variable "name" {
  type = string
  # Non-empty only -- this mirrors the provider, which applies no pattern here.
  # The AGGREGATE twin is stricter: letters, digits and hyphens, 3 to 63 chars.
}

variable "stream_analytics_job_name" {
  type = string
  # A NAME, not a Resource ID -- the aggregate twin is the one that takes an ID.
}

variable "resource_group_name" {
  type = string
  # Force-new, inherited from a shared schema helper. Must be the job's
  # resource group; nothing checks that.
}

variable "input" {
  type = list(object({
    type                    = string
    configuration_parameter = optional(bool, false)
  }))
  # ORDER IS THE CONTRACT -- a list, not a set. At least one required.
  # Types: any, array, bigint, datetime, float, nvarchar(max), record.
}

variable "output" {
  type = object({
    type = string
  })
  # An object, because the provider requires exactly one and caps it at one.
}

variable "script" {
  type = string
  # Stored, never compiled. NOT marked sensitive by the provider.
}

variable "timeouts" {
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null
  # Provider defaults: create 30m, read 5m, update 30m, delete 30m.
}
```

</details>

---

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Resource ID of the function | Emitted first |
| `name` | Name the query must call | force-new |
| `stream_analytics_job_name` | The job it belongs to | |
| `resource_group_name` | Resource group holding the job | |
| `stream_analytics_job_id` | The job's Resource ID, reconstructed | **what the aggregate takes** |
| `input_types` | Parameter types, in order | the signature |
| `input_count` | How many parameters | known at plan time |
| `configuration_parameter_positions` | Positions of the constants | positions, not a count |
| `takes_only_configuration_parameters` | True when nothing varies per row | usually a mistake |
| `output_type` | The single return type | |
| `returns_a_structure` | True for `record` or `array` | |
| `script_length` | Characters in the script | body never emitted |
| `script_sha256` | Fingerprint of the script | changes on reformat |
| `the_name_rule_is_looser_here_than_on_the_aggregate` | Constant `true` | |
| `the_aggregate_twin_names_the_job_by_id_instead` | Constant `true` | |
| `nothing_compiles_or_runs_the_script` | Constant `true` | |
| `the_declared_types_are_a_contract_with_the_query_not_the_script` | Constant `true` | |
| `input_order_is_the_argument_contract` | Constant `true` | |
| `script_formatting_changes_produce_a_diff` | Constant `true` | |
| `the_script_is_not_marked_sensitive` | Constant `true` | |
| `nothing_verifies_that_the_job_exists` | Constant `true` | |
| `force_new_fields` | All three identity arguments | |
| `force_new_fields_inherited_from_shared_schema_helpers` | `["resource_group_name"]` | invisible in the resource file |
| `fields_azure_returns_on_read` | Where drift is detectable | the script genuinely is |
| `create_refuses_an_existing_function` | Constant `true` | |
| `the_import_guard_can_be_disabled_by_a_provider_feature` | Constant `true` | the toggle is the caller's |
| `delete_tolerates_a_function_that_is_already_gone` | Constant `true` | |
| `this_resource_supports_no_azure_resource_tags` | Constant `true` | tag the job instead |

> No secret is emitted, and the script is deliberately not echoed back.

---

## 🧠 Architecture Notes

**Two resources, one idea, two shapes.** The scalar function and the user-defined aggregate are the same
concept at different granularity, and the provider models them inconsistently in two ways that matter. This
one takes the job as `stream_analytics_job_name` plus `resource_group_name`; the aggregate takes a single
`stream_analytics_job_id`. And this one validates `name` with a non-empty check while the aggregate enforces
`^[a-zA-Z0-9-]{3,63}$`, so `my_udf` and `ab` are legal here and rejected there — verified by comparing both
validators rather than inferred from one. A configuration that manages both therefore wires the same job two
different ways and can trip over one naming rule; this module emits `stream_analytics_job_id` so at least the
first half is solved in one place.

**The signature is positional, so `input` is a list.** Stream Analytics binds a query's arguments to these
parameters by position. Reordering the list is a silent rebinding — the plan shows a reordered list and
nothing else — which is exactly why the module keeps it a list rather than normalising it to a set, and why
`input_types` is emitted in order rather than sorted.

**Nothing between here and the running job checks the script.** It is not parsed, not compiled, not
arity-checked against `input`, not type-checked against `output`, and not run. The declared types are a
contract with the **query**, telling Stream Analytics how to marshal values; the JavaScript is untyped. The
module's one script heuristic — requiring the word `function` — catches an empty stub or a pasted file path
and is described as exactly that, because a check that implied more would be worse than none.

**Names, not bodies.** The provider does not mark `script` sensitive, so anything embedded in it is in plan
output and in state in clear. Re-emitting it as an output would put it in every consuming configuration's
state too, so this module emits `script_length` and `script_sha256` instead — enough for change review and
for comparing environments, without carrying the body. Note that the hash moves when the formatting does,
because the provider suppresses no differences on this field.

**A wrong resource group fails in a confusing place.** The Function Resource ID is composed from the resource
group, the job name and the function name without ever reading the job. A wrong resource group therefore
produces a syntactically perfect ID that addresses nothing, and the apply error names the function. Wiring
both values from their sibling modules removes the class entirely.

**Where each check actually fires.** The name checks, the job-name and resource-group checks, the type enums
and the input/output shape rules are module `validation {}` blocks: they refuse a bad configuration at `terraform plan`,
offline. The provider's own non-empty checks and its minimum-items rule fire there too. Whether the job
exists, and whether the script does anything useful, are decided at apply and at run time respectively.

**The `features {}` dependence.** The provider will not initialize without a caller-side
`provider "azurerm" { features {} }` block. That block also carries the toggle that can disable this
resource's create-time existence check.

---

## 🧱 Design Principles

| Concern | Default in this module | Opt-out |
|---|---|---|
| Input order | preserved — a list, never a set | none; order is the contract |
| Empty `input` | rejected, with a message naming the reason | none |
| `output` | modelled as an object, since the provider requires exactly one | — |
| Type values | the provider's seven, mirrored | none |
| Script contents | one minimal heuristic, described as one | — |
| Script in outputs | **never emitted**; length and hash instead | — |
| Job reference confusion | a Resource ID is rejected, naming the aggregate twin | — |
| Job existence | **not checked** — the module says so rather than pretending | — |
| Secrets | none accepted deliberately, none emitted | — |
| Tags | not supported by the resource | tag the job |

---

## 🚀 Runbook

```bash
terraform init -backend=false
terraform validate
terraform fmt -check
```

Pin the module with `?ref=v1.0.0` — never a branch. This module is authored and verified **plan-only**; a
human applies from CI.

---

## 🧪 Testing

**What `validate` and `fmt` cover, offline and without credentials**

- All 14 `validation {}` blocks — three on the name, three on the job name, two on the resource group, two on
  `input`, one on `output`, two on `script` and one on `timeouts` — each proven to fire from a deliberately
  bad `.tfvars` file, and each proven not to fire from two fully-populated valid ones.
- Every fixture was first checked to **parse**, because a malformed fixture reports no validation failure and
  reads exactly like a check that does not fire.
- The naming asymmetry is proven in **both directions**: a name with underscores passes here and is proven to
  fail on the aggregate's own fixtures.
- Every derived output expression, lifted into a console harness and driven in three states — a one-argument
  scalar, a two-argument function with a configuration parameter returning a record, and a degenerate case
  where every parameter is a constant.

**What only `terraform plan` or `apply` exercises**

- Whether the job exists in the named resource group.
- Whether a function of that name is already there, and whether the caller's `features {}` block has disabled
  the check that would catch it.

**What nothing in Terraform ever exercises**

- Whether the script compiles, matches its declared signature, or returns the declared type. The failure
  appears when the job runs.

---

## 💬 Example Output

```
id                                    = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-streaming-prod/providers/Microsoft.StreamAnalytics/streamingJobs/asa-telemetry/functions/udf-to-celsius"
name                                  = "udf-to-celsius"
stream_analytics_job_name             = "asa-telemetry"
resource_group_name                   = "rg-streaming-prod"
stream_analytics_job_id               = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-streaming-prod/providers/Microsoft.StreamAnalytics/streamingJobs/asa-telemetry"
input_types                           = ["float"]
input_count                           = 1
configuration_parameter_positions     = []
takes_only_configuration_parameters   = false
output_type                           = "float"
returns_a_structure                   = false
script_length                         = 74
script_sha256                         = "dc59d25313f1c892f1bd264a3c793b454f4b0ae57c9b9f9edd4d9fad2a53e233"
force_new_fields                      = ["name", "stream_analytics_job_name", "resource_group_name"]
```

---

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| The function applied but the job fails at run time | Nothing compiles or checks the script | Check the arity against `input_types`, and the return against `output_type` |
| The query cannot find the function | The name in the query does not match `name` | They must agree; the query lives on the job and is not managed here |
| A name that works on the function is rejected on the aggregate | The aggregate enforces letters, digits and hyphens, 3 to 63 chars | Adopt the stricter rule for both — `my_udf` becomes `my-udf` |
| `Invalid value for variable ... is a Resource ID` | The job's `id` was passed where a name belongs | This resource takes a name plus a resource group; the aggregate takes the ID |
| The apply failed naming the function, but the function is fine | The resource group or job name is wrong; the ID is composed without reading the job | Wire both from their sibling modules |
| A repository-wide reformat rewrote every function | The script has no difference suppressor | Expected; reformat deliberately |
| Reordering the input list changed behaviour | Arguments bind **positionally** | Restore the order; `input_types` shows it |
| `input must declare at least one parameter` | An empty list was passed | The provider requires one; a function taking nothing cannot be called |
| Two functions collide on create | A function of that name already exists | Import it, or pick another name; the guard can be disabled by a `features {}` toggle |
| `terraform destroy` succeeded on a function already deleted in the portal | Delete tolerates a not-found response | Expected; a clean destroy is not proof this configuration performed it |

---

## 🔗 Related Docs

- [`azurerm_stream_analytics_function_javascript_udf`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/stream_analytics_function_javascript_udf)
- [`azurerm_stream_analytics_function_javascript_uda`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/stream_analytics_function_javascript_uda)
- [`azurerm_stream_analytics_job`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/stream_analytics_job)
- Sibling modules: `terraform-azurerm-stream-analytics-job`,
  `terraform-azurerm-stream-analytics-function-javascript-uda`,
  `terraform-azurerm-stream-analytics-cluster`, `terraform-azurerm-resource-group`
- This module's [`SCOPE.md`](./SCOPE.md)

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
