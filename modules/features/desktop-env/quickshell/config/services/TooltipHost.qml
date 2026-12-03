pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import QtQuick

// Links a widget subtree to the tooltip layer that renders its tooltips, so
// widgets never carry a window reference of their own.
Singleton {
  id: root

  // Entries are { scope, layer }. Reassigning the list keeps every lookup
  // binding live when a layer registers or goes away.
  property var layers: []

  function attach(scope, layer) {
    if (!scope || !layer) return
    var kept = root.layers.filter(function(entry) { return entry.scope !== scope })
    root.layers = kept.concat([{ scope: scope, layer: layer }])
  }

  function detach(scope) {
    if (!scope) return
    root.layers = root.layers.filter(function(entry) { return entry.scope !== scope })
  }

  // Nearest enclosing scope wins, so nested UI can own a different layer.
  function forItem(item) {
    for (var node = item; node; node = node.parent) {
      for (var i = 0; i < root.layers.length; i++) {
        if (root.layers[i].scope === node) return root.layers[i].layer
      }
    }
    return null
  }
}
