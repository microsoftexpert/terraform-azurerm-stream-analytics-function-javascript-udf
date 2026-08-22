# SCOPE — terraform-azurerm-stream-analytics-function-javascript-udf

## Design intent

Creates one **JavaScript user-defined function** on a Stream Analytics job as the keystone
`azurerm_stream_analytics_function_javascript_udf` named `this` — a scalar routine the job's query can call
on each row. The module exists because this resource and its **aggregate twin are near-identical and differ
in two ways that bite**: this one names its job as a **name plus a resource group** while the aggregate takes
a **single Resource ID**, and this one validates `name` with a non-empty check while the aggregate enforces a
3-to-63-character pattern — so a name legal here is refused there.

## In scope

- `azurerm_stream_analytics_function_javascript_udf` — keystone `this` (single).

## Out of scope / consumed by id

- The **Stream Analytics job**, consumed by name and resource group, owned by
  `terraform-azurerm-stream-analytics-job`.
- 🔴 The job's **transformation query**, which is where this function is actually called from. It lives on
  the job resource, references the function by NAME, and is not managed here.
- The **user-defined aggregate**, owned by `terraform-azurerm-stream-analytics-function-javascript-uda` —
  the same idea over a window rather than a row, with a different job reference and a stricter name rule.
- The **JavaScript itself**, which nothing in this provider compiles, checks or runs.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `stream_analytics_job_name` | `string` | `terraform-azurerm-stream-analytics-job` output `name` |
| `resource_group_name` | `string` | `terraform-azurerm-resource-group` output `name` |

## 🔑 Required Azure RBAC Roles / Permissions

Least-privilege, at the smallest scope that works:

- **`Microsoft.StreamAnalytics/streamingJobs/functions/write`**, **`.../read`** and **`.../delete`** on the
  target job. A custom role scoped to the job is enough; **Contributor** on the job, or on its resource
  group, covers this more broadly than necessary.

> ⚠️ **Write access here is the ability to change what the job computes.** The script runs inside the
> streaming pipeline, and a plan shows a string.

> ℹ️ **Plan access is not credential access** — provided the script carries no credential. The provider does
> not mark it sensitive, so anything embedded there is in plan output and in state in clear.

## Azure Prerequisites

- An existing **Stream Analytics job**, in the resource group named here.
- A **transformation query on that job that calls this function**, or it computes nothing. That query is not
  managed by this module.
- The caller configures the `provider "azurerm" { features {} }` block, auth, and subscription.

## Emits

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
| `fields_azure_returns_on_read` | Where drift is detectable at all | drift review |
| `create_refuses_an_existing_function` | Constant true | import review |
| `the_import_guard_can_be_disabled_by_a_provider_feature` | Constant true | design rationale |
| `delete_tolerates_a_function_that_is_already_gone` | Constant true | destroy review |
| `this_resource_supports_no_azure_resource_tags` | Constant true | tagging policy |

> No secret is emitted, and the script is deliberately **not** echoed back — only its length and its hash.

## Provider gotchas

- 🔴 **`name` is checked only for being non-empty here**, while the aggregate twin enforces
  `^[a-zA-Z0-9-]{3,63}$`. `my_udf` and `ab` are accepted here and refused there — verified against both
  validators.
- 🔴 **The job is named as a name plus a resource group**, while the aggregate takes a single Resource ID.
  Both compose the same Function Resource ID; neither accepts the other's shape.
- 🔴 **Nothing compiles, parses or runs the script.** A syntax error, a wrong parameter count and a function
  that throws on every row all apply cleanly.
- 🔴 **Nothing verifies that the job exists.** The Function ID is composed from the resource group, the job
  name and the function name without reading the job, so a wrong resource group produces a well-formed ID
  pointing at nothing and fails at apply naming the function.
- ⚠️ **`input` requires at least one block** and reports its absence as a bare minimum-items error.
- ⚠️ **`output` is required and capped at one** — a UDF is scalar. This module takes it as an object.
- ⚠️ **Input order is the positional argument contract.** Reordering the list silently rebinds the query's
  arguments.
- ⚠️ **The script has no difference suppressor** — the provider's own source carries an unresolved note
  about adding one — so reformatting produces a diff.
- ⚠️ **`resource_group_name` gets its force-new from a shared schema helper**, so a search of the resource
  file alone under-reports the force-new set by one of three.
- **The seven types are `any`, `array`, `bigint`, `datetime`, `float`, `nvarchar(max)`, `record`** — the same
  seven the aggregate accepts; the two lists differ only in the order the provider's source writes them.
- **The import guard is real but feature-flag-wrapped**, and delete tolerates a not-found response.
- The provider will not initialize without a caller-side `features {}` block.

## Design decisions

- Per this module suite's standalone-module convention, the single keystone resource is named `this` and the
  Resource ID is emitted first.
- **`output` is modelled as an object rather than a single-element list.** The provider requires it and caps
  it at one, and a list of at most one required thing is an object with extra steps; the module renders the
  block statically for the same reason.
- **`input` stays a list**, deliberately, because its ORDER is the function's argument contract. A set would
  lose exactly the property that matters.
- 🔴 **The script is NOT emitted.** The provider does not mark it sensitive, so re-emitting it would copy
  anything embedded into every consuming configuration's state. The module emits `script_length` and
  `script_sha256` instead, which serve change review without carrying the body.
- Per this suite's rule to **catch the probable mistake**, `stream_analytics_job_name` rejects a Resource ID
  with a message that names the aggregate twin as the resource that wants one — the two modules are near
  enough that the confusion is predictable.
- **The `script` heuristic is minimal and stated as one.** Requiring the word `function` catches an empty
  stub or a pasted file path; it does not parse JavaScript, and the message says so rather than implying a
  check that does not exist.
- The reconstructed `stream_analytics_job_id` output exists so that a composition managing both function
  kinds can wire the aggregate from this module's result without re-deriving it.
- All argument, default, force-new and validation facts are confirmed against the live provider schema and
  the provider source at the pinned 4.x line; the naming asymmetry was verified by comparing both
  validators, and the shared type list by extracting both enums rather than reading one and assuming.
