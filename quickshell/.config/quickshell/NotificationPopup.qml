import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications as Notifications

Scope {
  id: notifScope

  Notifications.NotificationServer {
    id: notifServer
    bodySupported: true
    actionsSupported: true
    imageSupported: true
    bodyMarkupSupported: true

    onNotification: notification => {
      notification.tracked = true
    }
  }

  PanelWindow {
    id: notifWindow

    anchors {
      top: true
      right: true
      bottom: true
    }
    margins {
      top: Theme.marginTop
      right: Theme.marginRight
    }

    implicitWidth: Theme.popupWidthNormal
    // implicitHeight: 800
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    exclusiveZone: 0

    mask: Region { item: notifCol }
    visible: notifServer.trackedNotifications.values.length > 0

    Column {
      id: notifCol
      width: parent.width
      spacing: 0

      Repeater {
        model: notifServer.trackedNotifications

        Item {
          id: delegateRoot
          width: notifCol.width
          height: cardContent.implicitHeight + 20 + 8
          clip: true

          Rectangle {
            id: notifCard
            width: parent.width
            height: Math.max(0, parent.height - 8)
            radius: Theme.radius
            color: Theme.base
            border.color: Theme.border
            border.width: Theme.borderWidth

            property bool isClosing: false
            opacity: 0.0

            transform: Translate {
              id: cardTrans
              x: 30
            }

            Component.onCompleted: introAnim.start()

            ParallelAnimation {
              id: introAnim
              NumberAnimation { target: notifCard; property: "opacity"; from: 0.0; to: 1.0; duration: Theme.animationDuration; easing.type: Easing.OutCubic }
              NumberAnimation { target: cardTrans; property: "x"; from: 30; to: 0; duration: Theme.animationDuration; easing.type: Easing.OutCubic }
            }

            ParallelAnimation {
              id: exitSequence

              NumberAnimation { target: notifCard; property: "opacity"; to: 0.0; duration: 140; easing.type: Easing.OutQuad }
              NumberAnimation { target: cardTrans; property: "x"; to: 40; duration: 140; easing.type: Easing.OutQuad }

              SequentialAnimation {
                PauseAnimation { duration: 40 }
                NumberAnimation {
                  target: delegateRoot
                  property: "height"
                  to: 0
                  duration: 140
                  easing.type: Easing.OutCubic
                }
              }

              onFinished: modelData.dismiss()
            }

            function closeNotification() {
              if (!isClosing) {
                isClosing = true
                expireTimer.stop()
                exitSequence.start()
              }
            }

            Timer {
              id: expireTimer
              interval: (modelData.expireTimeout && modelData.expireTimeout > 0) ? (modelData.expireTimeout * 1000) : 5000
              running: !cardHover.hovered && !notifCard.isClosing
              onTriggered: notifCard.closeNotification()
            }

            HoverHandler {
              id: cardHover
            }

            ColumnLayout {
              id: cardContent
              anchors.fill: parent
              anchors.margins: Theme.paddingLarge
              spacing: Theme.spacingMedium

              RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMedium

                Image {
                  visible: modelData.appIcon !== ""
                  source: modelData.appIcon
                  sourceSize: Qt.size(24, 24)
                  asynchronous: true
                  Layout.preferredWidth: 14
                  Layout.preferredHeight: 14
                  fillMode: Image.PreserveAspectFit
                }

                Text {
                  visible: modelData.appIcon === ""
                  text: "󰂚"
                  color: Theme.accent
                  font.pixelSize: Theme.fontSize
                }

                Text {
                  text: modelData.appName || "Notifica"
                  color: Theme.subtle
                  font.family: Theme.fontFamily
                  font.pixelSize: Theme.fontSize
                  font.bold: true
                  Layout.fillWidth: true
                  elide: Text.ElideRight
                }

                Rectangle {
                  id: copyBtn
                  implicitWidth: 18
                  implicitHeight: 18
                  radius: Theme.radiusSmall
                  color: copyMouse.containsMouse ? Theme.overlay : "transparent"

                  property bool isCopied: false

                  Timer {
                    id: copyTimer
                    interval: 1200
                    onTriggered: copyBtn.isCopied = false
                  }

                  Text {
                    anchors.centerIn: parent
                    text: copyBtn.isCopied ? "󰄬" : "󰅍"
                    color: copyBtn.isCopied ? Theme.accent : (copyMouse.containsMouse ? Theme.text : Theme.subtle)
                    font.pixelSize: Theme.fontSizeSmall
                  }

                  MouseArea {
                    id: copyMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                      let msg = modelData.body || ""
                      Quickshell.execDetached(["wl-copy", msg])
                      copyBtn.isCopied = true
                      copyTimer.restart()
                    }
                  }
                }

                Text {
                  text: "󰅖"
                  color: closeMouse.containsMouse ? Theme.error : Theme.subtle
                  font.pixelSize: Theme.fontSize

                  MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: notifCard.closeNotification()
                  }
                }
              }

              Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.overlay }

              RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingLarge

                Image {
                  visible: modelData.image !== ""
                  source: modelData.image
                  sourceSize: Qt.size(84, 84)
                  Layout.preferredWidth: 42
                  Layout.preferredHeight: 42
                  fillMode: Image.PreserveAspectCrop
                  asynchronous: true
                }

                ColumnLayout {
                  Layout.fillWidth: true
                  spacing: 2

                  Text {
                    Layout.fillWidth: true
                    text: modelData.summary || ""
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMedium
                    font.bold: true
                    wrapMode: Text.Wrap
                    elide: Text.ElideRight
                    maximumLineCount: 2
                  }

                  Text {
                    Layout.fillWidth: true
                    text: modelData.body || ""
                    color: Theme.subtle
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    wrapMode: Text.Wrap
                    elide: Text.ElideRight
                    maximumLineCount: 3
                  }
                }
              }

              RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMedium
                visible: modelData.actions && modelData.actions.length > 0

                Repeater {
                  model: modelData.actions

                  Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 24
                    radius: Theme.radiusSmall
                    color: actMouse.containsMouse ? Theme.overlay : Theme.surface

                    Text {
                      anchors.centerIn: parent
                      text: modelData.text
                      color: Theme.accent
                      font.family: Theme.fontFamily
                      font.pixelSize: Theme.fontSizePopup
                      font.bold: true
                    }

                    MouseArea {
                      id: actMouse
                      anchors.fill: parent
                      hoverEnabled: true
                      cursorShape: Qt.PointingHandCursor
                      onClicked: {
                        modelData.invoke()
                        notifCard.closeNotification()
                      }
                    }
                  }
                }
              }
            }

            MouseArea {
              anchors.fill: parent
              z: -1
              cursorShape: Qt.PointingHandCursor
              onClicked: notifCard.closeNotification()
            }
          }
        }
      }
    }
  }
}
