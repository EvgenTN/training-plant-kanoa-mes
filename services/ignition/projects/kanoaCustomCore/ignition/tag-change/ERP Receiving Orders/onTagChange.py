def onTagChange(initialChange, newValue, previousValue, event, executionCount):
	if newValue.value:
		custom.erp.mqtt.handleInboundOrder(newValue.value)