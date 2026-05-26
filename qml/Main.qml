import QtQuick 2.4
import Ubuntu.Components 1.3
import QtQuick.LocalStorage 2.0

MainView {
    width: units.gu(45)
    height: units.gu(75)

    property bool previewMode: false
    property string searchText: ""
    property int editIndex: -1
    property bool isEditing: false
    property bool darkMode: false

    function getDatabase() {
        return LocalStorage.openDatabaseSync(
            "NoteFlowDB",
            "1.0",
            "Notes Database",
            1000000
        )
    }

    function initializeDatabase() {
        var db = getDatabase()

        db.transaction(function(tx) {
            tx.executeSql(
                'CREATE TABLE IF NOT EXISTS notes(' +
                'id INTEGER PRIMARY KEY AUTOINCREMENT,' +
                'content TEXT,' +
                'category TEXT)'
            )
        })
    }

    function loadNotes() {
        notesModel.clear()

        var db = getDatabase()
        db.transaction(function(tx) {
            var results = tx.executeSql('SELECT * FROM notes')

            for (var i = 0; i < results.rows.length; i++) {
                notesModel.append({
                    noteId: results.rows.item(i).id,
                    noteText: results.rows.item(i).content,
                    noteCategory: results.rows.item(i).category
                })
            }
        })
    }

    Component.onCompleted: {
        initializeDatabase()
        loadNotes()
    }

    Page {

        Rectangle {
            anchors.fill: parent
            color: darkMode ? "#1e1e1e" : "#f5f5f5"
            z: -1
        }

        title: "NoteFlow"

        Column {
            anchors.fill: parent
            anchors.margins: units.gu(2)
            spacing: units.gu(2)

            // 🌙 DARK MODE BUTTON
            Button {
                text: darkMode ? "Light Mode" : "Dark Mode"
                width: parent.width

                onClicked: {
                    darkMode = !darkMode
                }
            }

            // 📝 INPUT
            TextArea {
                id: noteInput
                width: parent.width
                height: previewMode ? 0 : units.gu(12)
                visible: !previewMode
                placeholderText: "Write your note..."
                textFormat: TextEdit.PlainText
            }

            // CATEGORY
            OptionSelector {
                id: categoryBox
                width: parent.width
                model: ["General", "Ubuntu", "DevOps", "Work", "Ideas", "Personal"]
            }

            // EDITOR / PREVIEW
            Row {
                width: parent.width
                spacing: units.gu(1)

                Button {
                    text: "Editor"
                    width: parent.width / 2 - units.gu(1)
                    onClicked: previewMode = false
                }

                Button {
                    text: "Preview"
                    width: parent.width / 2 - units.gu(1)
                    onClicked: previewMode = true
                }
            }

            Rectangle {
                width: parent.width
                height: units.gu(16)
                visible: previewMode
                color: darkMode ? "#2c2c2c" : "#ffffff"
                border.color: "#cccccc"
                radius: 8

                ScrollView {
                    anchors.fill: parent
                    anchors.margins: units.gu(1)

                    Label {
                        width: parent.width
                        wrapMode: Text.Wrap
                        color: darkMode ? "white" : "black"
                        textFormat: Text.RichText

                        text: noteInput.text
                            .replace(/^# (.*$)/gim, "<h1>\\1</h1>")
                            .replace(/^## (.*$)/gim, "<h2>\\1</h2>")
                            .replace(/\*\*(.*?)\*\*/gim, "<b>\\1</b>")
                            .replace(/\*(.*?)\*/gim, "<i>\\1</i>")
                            .replace(/\n/g, "<br>")
                    }
                }
            }

            // 💾 SAVE / UPDATE BUTTON
            Button {
                text: isEditing ? "Update Note" : "Save Note"
                width: parent.width

                onClicked: {

                    if (noteInput.text === "") return

                    var category = categoryBox.selectedIndex >= 0
                        ? categoryBox.model[categoryBox.selectedIndex]
                        : "General"

                    var db = getDatabase()

                    db.transaction(function(tx) {

                        if (isEditing) {

                            tx.executeSql(
                                'UPDATE notes SET content=?, category=? WHERE id=?',
                                [noteInput.text, category, notesModel.get(editIndex).noteId]
                            )

                            isEditing = false
                            editIndex = -1

                        } else {

                            tx.executeSql(
                                'INSERT INTO notes(content, category) VALUES(?, ?)',
                                [noteInput.text, category]
                            )
                        }
                    })

                    loadNotes()
                    noteInput.text = ""
                }
            }

            Label {
                text: "Saved Notes"
                fontSize: "large"
                color: darkMode ? "white" : "black"
            }

            TextField {
                width: parent.width
                placeholderText: "Search notes..."
                onTextChanged: searchText = text
            }

            ListView {
                width: parent.width
                height: units.gu(30)

                model: ListModel {
                    id: notesModel
                }

                delegate: Rectangle {
                    width: parent.width
                    height: units.gu(10)
                    radius: 8
                    color: darkMode ? "#2c2c2c" : "#f0f0f0"

                    visible: model.noteText.toLowerCase().includes(searchText.toLowerCase())

                    Column {
                        anchors.fill: parent
                        anchors.margins: units.gu(1)
                        spacing: units.gu(1)

                        Label {
                            text: model.noteText
                            wrapMode: Text.Wrap
                            color: darkMode ? "white" : "black"
                        }

                        Label {
                            text: "Category: " + model.noteCategory
                            fontSize: "small"
                            color: "#888888"
                        }

                        Row {
                            spacing: units.gu(1)

                            Button {
                                text: "Edit"
                                onClicked: {
                                    noteInput.text = model.noteText
                                    editIndex = index
                                    isEditing = true
                                    previewMode = false
                                }
                            }

                            Button {
                                text: "Delete"
                                onClicked: {
                                    var db = getDatabase()
                                    db.transaction(function(tx) {
                                        tx.executeSql(
                                            'DELETE FROM notes WHERE id=?',
                                            [model.noteId]
                                        )
                                    })
                                    loadNotes()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
