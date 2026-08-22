###############################################################################
# terraform-azurerm-stream-analytics-function-javascript-udf
#   One JavaScript user-defined FUNCTION on a Stream Analytics job.
#
#   A thin, total renderer. `input` is rendered as a dynamic block over the
#   list, preserving its order -- which is the function's positional argument
#   contract. `output` is rendered as a single static block, because the
#   provider caps it at one and requires it: a list of at most one required
#   thing is an object.
#
#   Nothing here compiles, parses or runs the script.
###############################################################################

resource "azurerm_stream_analytics_function_javascript_udf" "this" {
  name = var.name

  stream_analytics_job_name = var.stream_analytics_job_name
  resource_group_name       = var.resource_group_name

  script = var.script

  dynamic "input" {
    for_each = var.input
    content {
      type                    = input.value.type
      configuration_parameter = input.value.configuration_parameter
    }
  }

  output {
    type = var.output.type
  }

  dynamic "timeouts" {
    for_each = var.timeouts != null ? [var.timeouts] : []
    content {
      create = timeouts.value.create
      read   = timeouts.value.read
      update = timeouts.value.update
      delete = timeouts.value.delete
    }
  }
}
