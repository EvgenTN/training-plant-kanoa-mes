# Static checks (T018), 2026-12-11

## JSON parse (`python3 -m json.tool`)
```
OK components/lotOperationEditor
OK components/outputLotEventEditor
OK training/receiveMaterial
```

## Inline script syntax (changed scripts only, compiled inside a function wrapper)
```
10 changed script(s), 0 failure(s)
   /propConfig/custom.display/binding/transforms/0/code
   /propConfig/custom.lotOperationEventInfo/binding/transforms/0/code
   /root/children/0/children/0/propConfig/props.enabled/binding/transforms/0/code
   /root/children/0/children/0/propConfig/props.placeholder.text/binding/transforms/0/code
   /root/children/2/children/1/children/1/events/component/onActionPerformed/config/script
   /root/children/2/children/1/children/1/propConfig/meta.tooltip.text/binding/transforms/0/code
   /root/children/2/children/1/children/1/propConfig/props.enabled/binding/transforms/0/code
   /root/children/2/children/1/children/2/events/component/onActionPerformed/config/script
   /root/scripts/customMethods/0/script
   /root/scripts/messageHandlers/1/script
4 changed script(s), 0 failure(s)
   /propConfig/custom.lotEventInfo/binding/transforms/0/code
   /root/children/0/children/5/propConfig/props.value/binding/transforms/0/code
   /root/children/10/children/0/events/component/onActionPerformed/config/script
   /root/scripts/messageHandlers/3/script
```

This is a Python 3 compile of Jython 2.7-compatible code. It catches syntax and indentation errors only, not runtime behaviour.

## Vendor project untouched (`git diff --stat -- services/ignition/projects/kanoaAPP`)
```
(empty)
```

## Scope
Only the three view.json files were changed by this feature. The serializer matches Ignition's export format (sorted keys, 2-space indent, Gson escaping), so diffs contain only real changes. Pre-existing uncommitted edits to receiveMaterial resource.json and thumbnail.png are not from this feature (see baseline.txt).

## sha256 after
095c980cecc77bf07c1765aa6e750c140f342fc0b346828f6d4377f0a013dfdb  services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/lotOperationEditor/view.json
db1424e247c2fa654466a826d3ee180726796b51a758262831c63c70154a2e44  services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/outputLotEventEditor/view.json
b66178cdcd914df9c2f92263b2c14cebeb083bf79f4b7b4b8cdc53b9704ee783  services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/training/receiveMaterial/view.json
