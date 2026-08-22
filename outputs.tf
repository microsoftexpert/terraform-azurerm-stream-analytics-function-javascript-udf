###############################################################################
# Outputs -- azurerm_stream_analytics_function_javascript_udf
#
#   The Resource ID first, then the job parsed out of it, then the function's
#   signature, then the facts a plan cannot show.
#
#   No secret is emitted. The `script` is deliberately NOT echoed back: the
#   provider does not mark it sensitive, and re-emitting it would copy anything
#   embedded in it into every consuming configuration's state as well.
###############################################################################

output "id" {
  description = "Resource ID of the user-defined function. Emitted first. Shape: /subscriptions/SUB/resourceGroups/RG/providers/Microsoft.StreamAnalytics/streamingJobs/JOB/functions/NAME. The AGGREGATE twin produces an ID of exactly this shape from a different set of arguments."
  value       = azurerm_stream_analytics_function_javascript_udf.this.id
}

output "name" {
  description = "Name of the function, as Azure holds it -- and the identifier the job's transformation query must call. Renaming forces replacement here and silently breaks every reference in that query, which this provider does not manage."
  value       = azurerm_stream_analytics_function_javascript_udf.this.name
}

output "stream_analytics_job_name" {
  description = "Name of the Stream Analytics job this function belongs to, as Azure holds it."
  value       = azurerm_stream_analytics_function_javascript_udf.this.stream_analytics_job_name
}

output "resource_group_name" {
  description = "Resource group holding the job, as Azure holds it. This resource takes it as its own argument; the AGGREGATE twin derives it from the job's Resource ID instead."
  value       = azurerm_stream_analytics_function_javascript_udf.this.resource_group_name
}

output "stream_analytics_job_id" {
  description = "Resource ID of the Stream Analytics job, reconstructed from the first nine elements of this resource's ID. Emitted because this module takes the job as a NAME and a resource group, while its aggregate twin takes exactly this value -- so a composition managing both kinds can wire them from one place."
  value       = join("/", slice(split("/", azurerm_stream_analytics_function_javascript_udf.this.id), 0, 9))
}

###############################################################################
# The function's signature
###############################################################################

output "input_types" {
  description = "The declared parameter types, IN ORDER. The order is the contract: Stream Analytics matches the query's arguments positionally, so this list read top to bottom is the function's signature."
  value       = [for i in var.input : i.type]
}

output "input_count" {
  description = "How many parameters the function declares, taken from the configuration so that it is known at plan time. A query calling it with a different number of arguments fails at run time, not at apply."
  value       = length(var.input)
}

output "configuration_parameter_positions" {
  description = "The zero-based positions of the parameters marked as configuration parameters -- constants supplied once from the query rather than per row. Emitted as positions rather than as a count because position is what the query has to match."
  value       = [for i, p in var.input : i if p.configuration_parameter]
}

output "takes_only_configuration_parameters" {
  description = "True when every declared parameter is a configuration parameter, so the function receives no per-row data at all. Legal, and occasionally intended for a function that returns a constant or reads a lookup table -- but far more often it means a per-row parameter was marked as configuration by mistake."
  value       = length(var.input) > 0 && alltrue([for i in var.input : i.configuration_parameter])
}

output "output_type" {
  description = "The single type the function returns. A UDF is scalar, so there is exactly one."
  value       = azurerm_stream_analytics_function_javascript_udf.this.output[0].type
}

output "returns_a_structure" {
  description = "True when the function returns `record` or `array` rather than a scalar value. Legal and often deliberate, but the query then has to unpack the result -- and nothing here can tell you whether it does."
  value       = contains(["record", "array"], var.output.type)
}

output "script_length" {
  description = "Length of the script in characters, from the configuration. Emitted instead of the script itself so a plan review can see that a body changed, and by roughly how much, without the body entering another configuration's state."
  value       = length(var.script)
}

output "script_sha256" {
  description = "SHA-256 of the script exactly as supplied. A stable fingerprint for change review and for comparing the same function across environments, again without emitting the body. Note that formatting changes alter it, because the provider suppresses no differences on this field."
  value       = sha256(var.script)
}

###############################################################################
# Facts that are consequential, invisible in state, and inferable from nothing
# else. Each was confirmed against the provider source at the pinned 4.x line,
# and both validators were compared before the asymmetry was written down.
###############################################################################

output "the_name_rule_is_looser_here_than_on_the_aggregate" {
  description = "Always true, and verified by comparing the two validators. This resource checks `name` for being non-empty and nothing else; the user-defined AGGREGATE resource enforces letters, numbers and hyphens only, between 3 and 63 characters. So \"my_udf\", \"ab\" and \"my.udf\" are all accepted here and refused there. A naming convention proven against one of the pair does not necessarily carry to the other -- adopting the aggregate's stricter rule everywhere is the way to have one convention rather than two."
  value       = true
}

output "the_aggregate_twin_names_the_job_by_id_instead" {
  description = "Always true. This resource takes `resource_group_name` and `stream_analytics_job_name` as two separate strings; `azurerm_stream_analytics_function_javascript_uda` takes a single `stream_analytics_job_id`. Both compose the SAME Function Resource ID underneath, and neither accepts the other's shape -- so a configuration managing both kinds wires the same job two different ways. The stream_analytics_job_id output above exists to make that cheap."
  value       = true
}

output "nothing_compiles_or_runs_the_script" {
  description = "Always true. The script is stored verbatim: nothing parses the JavaScript, checks that its parameter count matches the declared inputs, checks that it returns the declared output type, or executes it. A syntax error, a wrong arity and a function that throws on every row all apply cleanly and in the usual time. The failure appears in the running job."
  value       = true
}

output "the_declared_types_are_a_contract_with_the_query_not_the_script" {
  description = "Always true. The seven types tell Stream Analytics how to marshal values into and out of the function; the JavaScript itself is untyped and unchecked. A script that ignores its parameters or returns something other than the declared type is accepted at every stage before the job runs."
  value       = true
}

output "input_order_is_the_argument_contract" {
  description = "Always true. Stream Analytics matches a query's arguments to these parameters POSITIONALLY, so reordering the input list silently changes which argument lands in which JavaScript parameter -- with no error and no sign of it beyond the diff on the list itself. That is why the input is a list rather than a set."
  value       = true
}

output "script_formatting_changes_produce_a_diff" {
  description = "Always true. The provider applies no difference suppressor to the script -- its own source carries an unresolved note about adding one for JavaScript -- so reindenting or reformatting the body is a change to Terraform and a no-op to Stream Analytics. Worth knowing before running a formatter across a repository."
  value       = true
}

output "the_script_is_not_marked_sensitive" {
  description = "Always true, and it is why this module emits a length and a hash rather than the script itself. The provider does not mark the field sensitive, so anything embedded in it appears in plan output and is written to state in clear -- and re-emitting it as an output would copy that into every consuming configuration's state as well. A function needing a credential should take it as a configuration parameter from the query."
  value       = true
}

output "nothing_verifies_that_the_job_exists" {
  description = "Always true, and it is a consequence of taking the job as a name rather than as an ID. The provider composes the Function Resource ID from the resource group, the job name and the function name without reading the job first, so a misspelled job name or a wrong resource group produces a well-formed ID pointing at nothing. The failure is at apply, and it names the function rather than the job."
  value       = true
}

output "force_new_fields" {
  description = "Arguments that force replacement, verified against the provider source at the pinned 4.x line. `resource_group_name` gets its force-new behaviour from a shared schema helper rather than from this resource's own definition, so a search of the resource file alone under-reports the set by one of three. The signature and the script all update in place."
  value       = ["name", "stream_analytics_job_name", "resource_group_name"]
}

output "force_new_fields_inherited_from_shared_schema_helpers" {
  description = "The force-new arguments that get that behaviour from the provider's shared schema helpers rather than from this resource's own definition. They do not appear where a reader would look for them."
  value       = ["resource_group_name"]
}

output "fields_azure_returns_on_read" {
  description = "The fields the provider repopulates from Azure on every read, so these are the only ones in which drift is detectable at all. The script and the full signature come back from the service, so an edit made in the portal IS visible as drift."
  value       = ["name", "stream_analytics_job_name", "resource_group_name", "script", "input", "output"]
}

output "create_refuses_an_existing_function" {
  description = "Always true. The create path performs a real existence check and fails with an import error rather than overwriting a function of the same name that is already there."
  value       = true
}

output "the_import_guard_can_be_disabled_by_a_provider_feature" {
  description = "Always true. The existence check above is wrapped in a provider-level feature toggle that permits overwriting existing resources on create. The toggle lives in the CALLER's provider configuration, not in this module, so the protection is only as strong as the root module's provider block -- and a module cannot see, set, or report the setting in force."
  value       = true
}

output "delete_tolerates_a_function_that_is_already_gone" {
  description = "Always true. The delete path ignores a not-found response, so destroying a function someone has already removed in the portal succeeds rather than failing. Convenient, and worth knowing: a clean destroy is not by itself evidence that this configuration performed it."
  value       = true
}

output "this_resource_supports_no_azure_resource_tags" {
  description = "Always true. The pinned 4.x schema exposes no `tags` argument on this resource -- confirmed field by field -- so a tagging policy cannot reach it. Tag the Stream Analytics job instead; stream_analytics_job_id above is emitted for exactly that."
  value       = true
}
