import QtQuick
import "../components"

Page {
  id: view

  property var island
  readonly property var items: island.notifHistory || []
  readonly property var groups: {
    var map = {}
    var order = []
    for (var i = 0; i < items.length; i++) {
      var item = items[i]
      var app = String(item.appName || "System")
      if (!map[app]) {
        map[app] = { appName: app, iconUrl: item.iconUrl || "", entries: [] }
        order.push(map[app])
      }
      map[app].entries.push(item)
    }
    return order
  }
  implicitHeight: Math.max(130, col.implicitHeight + 8)

  onShownChanged: if (shown && island) island.unreadNotifs = 0

  Column {
    id: col
    width: parent.width
    spacing: 8

    Row {
      width: parent.width
      spacing: 8

      Label {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - (clearBtn.visible ? clearBtn.width + 8 : 0)
        text: items.length > 0 ? ("Notifications (" + items.length + ")") : "Notifications"
        font.pixelSize: 13
        strong: true
        color: Theme.secondary
      }

      IslandButton {
        id: clearBtn
        visible: view.items.length > 0
        text: "Clear All"
        size: 26
        onClicked: view.island.clearNotifications()
      }
    }

    Item {
      width: parent.width
      height: 84
      visible: view.items.length === 0

      Column {
        anchors.centerIn: parent
        spacing: 6
        Icon {
          anchors.horizontalCenter: parent.horizontalCenter
          name: "bell"
          size: 22
          color: Theme.tertiary
        }
        Label {
          anchors.horizontalCenter: parent.horizontalCenter
          text: "No recent notifications"
          font.pixelSize: 12
          color: Theme.tertiary
        }
      }
    }

    Flickable {
      id: scroll
      visible: view.items.length > 0
      width: parent.width
      height: Math.min(280, groupsCol.implicitHeight)
      contentWidth: width
      contentHeight: groupsCol.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: groupsCol
        width: scroll.width
        spacing: 10

        Repeater {
          model: view.groups
          delegate: Column {
            id: groupCol
            required property var modelData
            width: groupsCol.width
            spacing: 4

            // Group header: app icon + app name + count
            Row {
              width: parent.width
              spacing: 6
              Icon {
                anchors.verticalCenter: parent.verticalCenter
                size: 13
                name: groupCol.modelData.iconUrl ? "" : "bell"
                source: groupCol.modelData.iconUrl || ""
                color: Theme.secondary
              }
              Label {
                anchors.verticalCenter: parent.verticalCenter
                text: groupCol.modelData.appName
                font.pixelSize: 11
                strong: true
                color: Theme.secondary
              }
              Label {
                anchors.verticalCenter: parent.verticalCenter
                text: "(" + groupCol.modelData.entries.length + ")"
                font.pixelSize: 10
                color: Theme.tertiary
              }
            }

            Repeater {
              model: groupCol.modelData.entries
              delegate: Rectangle {
                id: rowCard
                required property var modelData
                width: groupCol.width
                height: rowCol.implicitHeight + 14
                radius: 8
                color: rowMouse.pressed ? Theme.fillPressed
                  : rowMouse.containsMouse ? Theme.fill
                  : Qt.rgba(Theme.inkColor.r, Theme.inkColor.g, Theme.inkColor.b, 0.05)
                border.width: 1
                border.color: modelData.critical ? Qt.rgba(Theme.red.r, Theme.red.g, Theme.red.b, 0.45) : Theme.ink(0.10)
                Behavior on color { ColorAnimation { duration: Theme.ms(120) } }

                MouseArea {
                  id: rowMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: view.island.openNotification(rowCard.modelData.id)
                }

                Row {
                  anchors.fill: parent
                  anchors.margins: 8
                  spacing: 10

                  Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28
                    height: 28
                    radius: 7
                    color: modelData.critical
                      ? Qt.rgba(Theme.red.r, Theme.red.g, Theme.red.b, 0.18)
                      : Qt.rgba(Theme.inkColor.r, Theme.inkColor.g, Theme.inkColor.b, 0.08)

                    Icon {
                      anchors.centerIn: parent
                      size: 16
                      name: modelData.iconUrl ? "" : "bell"
                      source: modelData.iconUrl || ""
                      color: modelData.critical ? Theme.red : Theme.fg
                    }
                  }

                  Column {
                    id: rowCol
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 28 - 24 - 20
                    spacing: 3

                    Row {
                      width: parent.width
                      spacing: 6
                      Label {
                        width: parent.width - timeLbl.width - 6
                        text: modelData.summary || "Notification"
                        font.pixelSize: 12
                        strong: true
                        color: modelData.critical ? Theme.red : Theme.fg
                        elide: Text.ElideRight
                      }
                      Label {
                        id: timeLbl
                        text: modelData.timeStr || ""
                        font.pixelSize: 10
                        color: Theme.tertiary
                        tabular: true
                      }
                    }

                    Label {
                      width: parent.width
                      visible: text !== ""
                      text: modelData.body || ""
                      font.pixelSize: 11
                      color: Theme.secondary
                      wrapMode: Text.WordWrap
                      maximumLineCount: 2
                      elide: Text.ElideRight
                    }

                    Row {
                      visible: modelData.actions && modelData.actions.length > 0
                      spacing: 6
                      Repeater {
                        model: rowCard.modelData.actions || []
                        delegate: IslandButton {
                          required property var modelData
                          text: modelData.text
                          size: 22
                          onClicked: {
                            view.island.invokeNotifAction(rowCard.modelData.id, modelData.identifier)
                            view.island.collapse()
                          }
                        }
                      }
                    }
                  }

                  Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 24
                    height: 24
                    Rectangle {
                      anchors.fill: parent
                      radius: 12
                      color: dismissMouse.containsMouse ? Theme.fillHover : "transparent"
                    }
                    Icon {
                      anchors.centerIn: parent
                      name: "x"
                      size: 12
                      color: dismissMouse.containsMouse ? Theme.fg : Theme.tertiary
                    }
                    MouseArea {
                      id: dismissMouse
                      anchors.fill: parent
                      hoverEnabled: true
                      cursorShape: Qt.PointingHandCursor
                      onClicked: view.island.removeNotification(rowCard.modelData.id)
                    }
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
