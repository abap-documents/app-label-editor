# Changes

## 0.5.2

A message names the row it is about. When a barcode refuses its content, the message was that of the library alone, and with up to 80 elements nothing said which one was meant.

A size or position that is no number, such as 62,5, is reported with an example instead of the raw text of the conversion error.

The layout grid works with the keyboard alone: Enter selects an element, Shift + Enter another one, and the arrow keys move them. Elements could only be selected and moved with a pointer, so without one only the last added element could be deleted.

A message of the layout grid, such as "Invalid layout file", ends with the next action that works.

A screen reader names every field by its label, and a click on a label goes to its field. The labels stood above the fields without a connection.

## 0.5.1

English only. The tools menu has no language button and no German texts. Its HTML link opens the email frame of the Text Block Editor.

Replace from grid with nothing pasted keeps the label and says "Paste grid rows first". It removed every element and reported "Add one to 80 elements."

The tools package is taken at the commit where the menu also opens with the Option key of a Mac (Option+M, Z and Y arrive there as µ, Ω and ¥), where `adoc-app-deps` stops when `package.json` and `web/package.json` name it at different commits, and where the unit tests no longer run the copy of `src` a page build left in `.deps`.

Built with abap-label 0.6.1: a `>` in a Code 128 barcode is printed as one.

Rows pasted with Windows line ends no longer keep the carriage return in the content, and an unknown type is reported with its row and the types there are.

The layout grid deletes every highlighted element, not only the last one. Its printer stock changes to Custom when the size or the resolution is changed by hand or a layout file is opened.

Replace from grid refuses rows the label cannot be made of and keeps the label with its picture. Any text replaced the elements before the error was shown.

Closing the file dialog of the layout grid without a file says nothing. It said "Invalid layout file". The same file can be opened again.

abaplint 2.120.154 with every rule that fits the code. The README lists the ones that are off and why.

GS1-128 data with a wrong check digit, length or date is refused, and the preview shows a QR code 10 dots lower, where two independent renderers of the printer language draw it.

## 0.5.0

Add an explicit return option for the most recently rendered label.zpl in a Studio session. Use Preview first. The ordinary snapshot stays available without the file.

## 0.4.0

Add a bilingual tools menu, navigation between editors and local text undo and redo.

## 0.3.1

Mount the Studio return button after UI5 document replacement. Check the button after a project transfer in Chromium.

## 0.3.0

Apply stock presets, align selected elements and bind JSON rows in the grid. Open the layout directly in the editor. Return processed editor fields to the originating Studio project.

## 0.2.0

Accept temporary project data from Document Studio in the same browser tab.

Move groups on a grid, inspect approximate collisions and export numbered JSON batches. [Tools](https://abap-documents.github.io/app-label-editor/tools.html)
