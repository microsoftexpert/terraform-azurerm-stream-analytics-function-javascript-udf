###############################################################################
# Keystone -- azurerm_stream_analytics_function_javascript_udf
#   One JavaScript user-defined FUNCTION on a Stream Analytics job: a scalar
#   routine the job's query can call on each row.
#
#   READ THIS FIRST.
#
#   1. IT NAMES ITS JOB DIFFERENTLY FROM ITS AGGREGATE TWIN. This resource
#      takes `resource_group_name` AND `stream_analytics_job_name` as two
#      separate strings; the user-defined AGGREGATE resource takes a single
#      `stream_analytics_job_id`. The two produce the SAME Resource ID, and
#      neither accepts the other's shape -- so a configuration that manages
#      both wires the same job two different ways.
#
#   2. THE NAME RULE IS LOOSER HERE THAN ON THE AGGREGATE, AND THAT IS A TRAP.
#      This resource validates `name` with a non-empty check and nothing else,
#      while the aggregate enforces letters, numbers and hyphens only, 3 to 63
#      characters. So "my_udf" and "ab" are accepted here and REJECTED on the
#      aggregate -- a naming convention proven on one will not necessarily
#      carry to the other. Verified against both validators.
#
#   3. THE FUNCTION IS SCALAR: ONE `output` BLOCK, EXACTLY. `input` requires at
#      least one block and has no upper bound; `output` is required and capped
#      at one, because a scalar function returns a single value.
#
#   4. `script` IS STORED, NEVER COMPILED OR RUN. Nothing here parses the
#      JavaScript, checks that its signature matches the declared inputs and
#      output, or tests it. A script that throws on every row applies cleanly.
#
#   5. THE DECLARED TYPES ARE A CONTRACT WITH THE QUERY, NOT WITH THE SCRIPT.
#      They tell Stream Analytics how to marshal values in and out; the
#      JavaScript itself is untyped and unchecked. A mismatch surfaces at run
#      time, in the job, not at apply.
#
#   6. THIS RESOURCE SUPPORTS NO AZURE RESOURCE TAGS. Confirmed field by field
#      against the pinned 4.x schema. The universal tail is `timeouts` only.
###############################################################################

###############################################################################
# Identity and placement
###############################################################################

variable "name" {
  description = <<-EOT
    Name of the user-defined function, as the job's query will call it. REQUIRED and IMMUTABLE -- ForceNew.

    THE PROVIDER CHECKS ONLY THAT IT IS NON-EMPTY. There is no pattern and no length rule on this resource --
    unlike its AGGREGATE twin, which requires letters, numbers and hyphens only and between 3 and 63
    characters. A name such as "my_udf" or "ab" is accepted here and refused there.

    IF YOU MANAGE BOTH KINDS, ADOPT THE STRICTER RULE. Choosing names that satisfy the aggregate's pattern
    everywhere means one convention rather than two, and it is the convention this module's examples use.

    THE QUERY CALLS IT BY THIS NAME. Renaming forces replacement here and silently breaks every reference in
    the job's transformation query, which this provider does not manage and cannot see.
  EOT
  type        = string

  validation {
    condition     = length(trimspace(var.name)) > 0
    error_message = "name must not be empty or whitespace -- this mirrors the provider's own check, which is the only one it applies to this field on the UDF resource."
  }

  validation {
    condition     = !can(regex("[\r\n\t]", var.name))
    error_message = "name contains a line break or a tab. The provider applies no pattern to this field at all, so a control character picked up from a paste would be sent verbatim and become part of the Resource ID."
  }

  validation {
    condition     = var.name == trimspace(var.name)
    error_message = "name has leading or trailing whitespace. The provider does not trim it, and the value becomes both the Resource ID's last segment and the identifier the job's query must call."
  }
}

variable "stream_analytics_job_name" {
  description = <<-EOT
    Name of the Stream Analytics job this function belongs to. REQUIRED and IMMUTABLE -- ForceNew.

    THIS RESOURCE TAKES A NAME AND A RESOURCE GROUP; ITS AGGREGATE TWIN TAKES A RESOURCE ID. Both build the
    same Function Resource ID underneath, but the arguments are not interchangeable -- passing the job's `id`
    output here is the most likely mistake, and it is rejected below.

    WIRE IT FROM THE SIBLING MODULE'S `name` OUTPUT rather than retyping it, so that Terraform orders the job
    before its functions.
  EOT
  type        = string

  validation {
    condition     = length(trimspace(var.stream_analytics_job_name)) > 0
    error_message = "stream_analytics_job_name must not be empty or whitespace -- this mirrors the provider's own check."
  }

  validation {
    condition     = !startswith(var.stream_analytics_job_name, "/subscriptions/")
    error_message = "stream_analytics_job_name is a Resource ID. This resource takes the job's NAME and a separate resource_group_name -- pass the stream-analytics-job module's `name` output. Its AGGREGATE twin is the one that takes a single stream_analytics_job_id, which is where this shape belongs."
  }

  validation {
    condition     = !can(regex("/", var.stream_analytics_job_name))
    error_message = "stream_analytics_job_name contains a \"/\". A job name has no slash in it; the value becomes a path segment in the request."
  }
}

variable "resource_group_name" {
  description = <<-EOT
    Resource group holding the Stream Analytics job. REQUIRED and IMMUTABLE -- ForceNew, inherited from a
    shared schema helper rather than declared on this resource, which is why the force-new behaviour is not
    visible where a reader would look for it.

    IT MUST BE THE JOB'S RESOURCE GROUP. Nothing here checks that: the provider composes the Function ID from
    this value, the job name and the function name without reading the job, so a wrong resource group
    produces a well-formed ID pointing at nothing and fails at apply.

    THE AGGREGATE TWIN HAS NO SUCH ARGUMENT -- it derives the resource group from the job's Resource ID.
  EOT
  type        = string

  validation {
    condition     = length(trimspace(var.resource_group_name)) > 0
    error_message = "resource_group_name must not be empty or whitespace."
  }

  validation {
    condition     = !startswith(var.resource_group_name, "/subscriptions/")
    error_message = "resource_group_name looks like an Azure Resource ID. This field takes the resource group's NAME -- pass the resource-group module's `name` output rather than its `id`."
  }
}

###############################################################################
# The function's signature
###############################################################################

variable "input" {
  description = <<-EOT
    The parameters the function accepts, IN ORDER. REQUIRED, and at least one is mandatory.

      input = [
        { type = "bigint" },
        { type = "nvarchar(max)", configuration_parameter = true },
      ]

    ORDER IS THE CONTRACT. Stream Analytics matches arguments positionally, so reordering this list silently
    changes which query argument lands in which JavaScript parameter. It is a list rather than a set for
    exactly that reason, and reordering produces a diff.

    AT LEAST ONE INPUT IS REQUIRED BY THE PROVIDER. An empty list fails with a minimum-items error rather
    than a helpful one, so this module rejects it with a message that says why.

    `configuration_parameter` MARKS A CONSTANT, NOT A DATA COLUMN. Defaults to false. A configuration
    parameter is supplied once from the query rather than per row, which is how a lookup table or a threshold
    is passed in.

    THE SEVEN TYPES ARE A CONTRACT WITH THE QUERY, NOT WITH THE SCRIPT. They tell Stream Analytics how to
    marshal values; the JavaScript is untyped and nothing checks that it agrees.
  EOT
  type = list(object({
    type                    = string
    configuration_parameter = optional(bool, false)
  }))

  validation {
    condition     = length(var.input) > 0
    error_message = "input must declare at least one parameter -- the provider requires a minimum of one and reports it as a bare minimum-items error. A function that takes nothing cannot be called from a Stream Analytics query."
  }

  validation {
    condition = alltrue([
      for i in var.input :
      contains(["any", "array", "bigint", "datetime", "float", "nvarchar(max)", "record"], i.type)
    ])
    error_message = "Each input type must be exactly one of: any, array, bigint, datetime, float, nvarchar(max), record -- lower case, and \"nvarchar(max)\" written in full with its parentheses. This mirrors the provider's own list. Note there is no \"string\", no \"int\" and no \"boolean\": use nvarchar(max), bigint and bigint respectively."
  }
}

variable "output" {
  description = <<-EOT
    The single value the function returns. REQUIRED, and exactly one.

      output = { type = "float" }

    A UDF IS SCALAR, SO THERE IS EXACTLY ONE. The provider models this as a list capped at one item; this
    module takes it as a plain object, because "a list of at most one required thing" is an object with extra
    steps.

    THE SAME SEVEN TYPES AS `input`. And the same caveat: it describes what Stream Analytics expects the
    script to hand back, and nothing checks that the script does.

    RETURNING `record` OR `array` IS LEGAL AND OFTEN WHAT YOU WANT for a function that builds a structure --
    but the query then has to unpack it, and nothing here can tell you whether it does.
  EOT
  type = object({
    type = string
  })

  validation {
    condition     = contains(["any", "array", "bigint", "datetime", "float", "nvarchar(max)", "record"], var.output.type)
    error_message = "output.type must be exactly one of: any, array, bigint, datetime, float, nvarchar(max), record -- lower case, and \"nvarchar(max)\" written in full with its parentheses. This mirrors the provider's own list."
  }
}

variable "script" {
  description = <<-EOT
    The JavaScript body of the function. REQUIRED; the provider checks only that it is non-empty.

      script = <<-JS
        function toCelsius(fahrenheit) {
          return (fahrenheit - 32) * 5 / 9;
        }
      JS

    IT IS STORED, NEVER COMPILED. Nothing in Terraform or the provider parses the JavaScript, checks that its
    parameter count matches `input`, or runs it. A syntax error applies cleanly and fails every row at run
    time. The provider's own source carries an unresolved note about adding a difference suppressor for
    JavaScript, so whitespace and formatting changes DO produce a diff.

    THE FUNCTION NAME INSIDE THE SCRIPT IS NOT `name`. Stream Analytics calls the entry point by the
    resource's `name`; the identifier in the script body is conventional and unchecked. Keeping them the same
    is a courtesy to whoever reads it next, not a requirement.

    KEEP SECRETS OUT OF IT. The field is not marked sensitive by the provider, so anything embedded appears
    in plan output and is written to state in clear. A function needing a credential should take it as a
    configuration parameter from the query instead.
  EOT
  type        = string

  validation {
    condition     = length(trimspace(var.script)) > 0
    error_message = "script must not be empty or whitespace -- this mirrors the provider's own check, which is the only validation it applies. Nothing compiles or runs the JavaScript at any stage."
  }

  validation {
    condition     = can(regex("function", var.script))
    error_message = "script does not contain the word \"function\", so it is unlikely to declare one. Stream Analytics expects a JavaScript function declaration as the body of a UDF. This check catches an empty stub or a file path pasted by mistake; it does not parse the JavaScript, and nothing else does either."
  }
}

###############################################################################
# Universal tail
#   azurerm_stream_analytics_function_javascript_udf exposes NO `tags`
#   argument in the pinned 4.x schema -- confirmed field by field against it --
#   so the tail is `timeouts` only. Tag the Stream Analytics job instead. There
#   is no `location`: the function is a child record of the job.
###############################################################################

variable "timeouts" {
  description = <<-EOT
    Optional per-operation timeouts as Go duration strings such as "30m" or "1h30m". Leave null for the
    provider defaults, which on this resource are create 30m, read 5m, update 30m and delete 30m.

    A key not declared in this object type is silently DISCARDED by Terraform's type conversion rather than
    reported, so a misspelled key produces no error and no timeout. Check the spelling.

    NONE OF THESE OPERATIONS COMPILES OR RUNS THE SCRIPT, so none of them is long in practice -- the 30m
    defaults are headroom rather than an expectation. `delete` tolerates a not-found response, so removing a
    function that is already gone succeeds.
  EOT
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null

  validation {
    condition = alltrue([
      for v in [
        try(var.timeouts.create, null),
        try(var.timeouts.read, null),
        try(var.timeouts.update, null),
        try(var.timeouts.delete, null),
      ] : v == null ? true : (can(regex("[a-z]$", v)) && !can(regex("[[:space:]]", v)))
    ])
    error_message = "Each timeouts value must be a Go duration string ending in its unit and containing no spaces, such as \"30m\", \"90s\" or \"1h30m\". A bare number like \"30\" or a phrase like \"30 minutes\" is not a duration. This check rejects only those two shapes; the provider parses the string itself."
  }
}
