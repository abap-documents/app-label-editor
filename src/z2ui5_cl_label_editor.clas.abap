CLASS z2ui5_cl_label_editor DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES z2ui5_if_app.
    DATA mv_status TYPE string.
    DATA mv_type TYPE string.
    TYPES: BEGIN OF ty_element,
             kind    TYPE string,
             x       TYPE string,
             y       TYPE string,
             size    TYPE string,
             content TYPE string,
             marked  TYPE abap_bool,
           END OF ty_element.
    DATA mt_elements TYPE STANDARD TABLE OF ty_element WITH DEFAULT KEY.
    DATA mv_width TYPE string.
    DATA mv_height TYPE string.
    DATA mv_dpm TYPE string.
    DATA mv_image TYPE string.
    DATA mv_layout TYPE string.
    DATA mv_zpl TYPE string.

  PROTECTED SECTION.
    DATA client TYPE REF TO z2ui5_if_client.
    DATA mv_svg TYPE string.
    METHODS example.
    METHODS import_rows.
    METHODS refresh.
    METHODS millimetres IMPORTING val TYPE string RETURNING VALUE(result) TYPE zabapdoc_cl_adoc_label=>ty_mm.
    METHODS add_element IMPORTING label TYPE REF TO zabapdoc_cl_adoc_label
                                  item  TYPE ty_element
                                  row   TYPE i.
    METHODS view_display.
    METHODS download IMPORTING content  TYPE xstring
                               mime     TYPE string
                               filename TYPE string.

ENDCLASS.

CLASS z2ui5_cl_label_editor IMPLEMENTATION.
  METHOD z2ui5_if_app~main.
    me->client = client.
    DATA event TYPE string.
    event = client->get_event( ).
    TRY.
        IF client->check_on_init( ) IS NOT INITIAL OR event = `EXAMPLE`.
          example( ).
        ENDIF.
        CASE event.
          WHEN `IMPORT`.
            import_rows( ).
          WHEN `TEXT` OR `QR` OR `CODE128` OR `GS1_128` OR `EAN13` OR `DATAMATRIX`.
            DATA temp11 TYPE z2ui5_cl_label_editor=>ty_element.
            CLEAR temp11.
            temp11-kind = event.
            temp11-x = `2`.
            temp11-y = `2`.
            DATA temp1 TYPE z2ui5_cl_label_editor=>ty_element-size.
            CASE event.
              WHEN `QR` OR `DATAMATRIX`.
                temp1 = `0.5`.
              WHEN OTHERS.
                temp1 = `4`.
            ENDCASE.
            temp11-size = temp1.
            DATA temp2 TYPE z2ui5_cl_label_editor=>ty_element-content.
            CASE event.
              WHEN `TEXT`.
                temp2 = `New text`.
              WHEN `GS1_128`.
                temp2 = `(00)34012345000000002`.
              WHEN `EAN13`.
                temp2 = `400638133393`.
              WHEN OTHERS.
                temp2 = `123456`.
            ENDCASE.
            temp11-content = temp2.
            INSERT temp11 INTO TABLE mt_elements.
          WHEN `REMOVE`.
            DELETE mt_elements WHERE marked = abap_true.
        ENDCASE.
        mv_type = `Success`.
        " Downloads always use the current input, even without a prior preview.
        refresh( ).
        IF mv_type <> `Error`.
          IF event = `ZPL`.
            download( content = z2ui5_cl_utk_util_context=>conv_get_xstring_by_string( mv_zpl )
                      mime = `text/plain` filename = `label.zpl` ).
          ENDIF.
          IF event = `SVG`.
            download( content = z2ui5_cl_utk_util_context=>conv_get_xstring_by_string( mv_svg )
                      mime = `text/plain` filename = `label.svg.txt` ).
          ENDIF.
        ENDIF.
        DATA error TYPE REF TO cx_root.
      CATCH cx_root INTO error.
        mv_type = `Error`.
        mv_status = error->get_text( ).
        IF event <> `IMPORT`.
          CLEAR: mv_zpl, mv_image, mv_svg.
        ENDIF.
    ENDTRY.

    view_display( ).
  ENDMETHOD.

  METHOD example.
    mv_width = `100`.
    mv_height = `50`.
    mv_dpm = `8`.
    DATA temp12 LIKE mt_elements.
    CLEAR temp12.
    DATA temp13 LIKE LINE OF temp12.
    temp13-kind = `TEXT`.
    temp13-x = `4`.
    temp13-y = `4`.
    temp13-size = `6`.
    temp13-content = `North warehouse`.
    INSERT temp13 INTO TABLE temp12.
    temp13-kind = `TEXT`.
    temp13-x = `4`.
    temp13-y = `14`.
    temp13-size = `4`.
    temp13-content = `Bin 04 / A-17`.
    INSERT temp13 INTO TABLE temp12.
    temp13-kind = `CODE128`.
    temp13-x = `4`.
    temp13-y = `23`.
    temp13-size = `14`.
    temp13-content = `47110086`.
    INSERT temp13 INTO TABLE temp12.
    temp13-kind = `QR`.
    temp13-x = `75`.
    temp13-y = `22`.
    temp13-size = `0.5`.
    temp13-content = `47110086`.
    INSERT temp13 INTO TABLE temp12.
    mt_elements = temp12.
  ENDMETHOD.

  METHOD import_rows.
    DATA rows TYPE string_table.
    DATA item TYPE ty_element.
    DATA items LIKE mt_elements.
    SPLIT replace( val = mv_layout sub = |\r| with = `` occ = 0 ) AT |\n| INTO TABLE rows.
    FIELD-SYMBOLS <row> LIKE LINE OF rows.
    LOOP AT rows ASSIGNING <row> WHERE table_line IS NOT INITIAL.
      CLEAR item.
      SPLIT <row> AT `;` INTO item-kind item-x item-y item-size item-content.
      INSERT item INTO TABLE items.
    ENDLOOP.
    IF items IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `Paste grid rows first. The label is unchanged.`.
    ENDIF.
    " rows the label cannot be made of do not replace the ones on screen
    DATA before LIKE mt_elements.
    before = mt_elements.
    mt_elements = items.
    TRY.
        refresh( ).
        DATA error TYPE REF TO cx_root.
      CATCH cx_root INTO error.
        mt_elements = before.
        RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error
          EXPORTING
            val      = `The label is unchanged.`
            previous = error.
    ENDTRY.
  ENDMETHOD.

  METHOD refresh.
    DATA width TYPE zabapdoc_cl_adoc_label=>ty_mm.
    width = millimetres( mv_width ).
    DATA height TYPE zabapdoc_cl_adoc_label=>ty_mm.
    height = millimetres( mv_height ).
    IF width <= 0 OR width > 500 OR height <= 0 OR height > 500.
      RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `Label width and height must be numbers between 0.01 and 500 mm, like 62.5.`.
    ENDIF.
    IF mt_elements IS INITIAL OR lines( mt_elements ) > 80.
      RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `Add one to 80 elements.`.
    ENDIF.
    DATA temp14 TYPE i.
    temp14 = mv_dpm.
    DATA label TYPE REF TO zabapdoc_cl_adoc_label.
    label = zabapdoc_cl_adoc_label=>create( width = width height = height resolution = temp14 ).
    FIELD-SYMBOLS <item> LIKE LINE OF mt_elements.
    LOOP AT mt_elements ASSIGNING <item>.
      add_element( label = label item = <item> row = sy-tabix ).
    ENDLOOP.
    mv_zpl = label->render( ).
    mv_svg = label->preview( ).
    mv_image = |data:image/svg+xml;base64,{ z2ui5_cl_utk_util_context=>conv_encode_x_base64(
        z2ui5_cl_utk_util_context=>conv_get_xstring_by_string( mv_svg ) ) }|.
    mv_status = |{ mv_width } x { mv_height } mm / { mv_dpm } dots per mm / { lines( mt_elements ) } elements. Verify the print on your device.|.
  ENDMETHOD.

  METHOD millimetres.
    " A text that is no number, or has a comma, is outside of every range that is checked.
    " Converted from a variable: the result of a function in its place could not be caught.
    result = -1.
    DATA text TYPE string.
    text = condense( val ).
    TRY.
        IF text NA `,` AND text IS NOT INITIAL.
          result = text.
        ENDIF.
      CATCH cx_sy_conversion_error.
        result = -1.
    ENDTRY.
  ENDMETHOD.

  METHOD add_element.
    DATA width TYPE zabapdoc_cl_adoc_label=>ty_mm.
    width = millimetres( mv_width ).
    DATA height TYPE zabapdoc_cl_adoc_label=>ty_mm.
    height = millimetres( mv_height ).
    DATA x TYPE zabapdoc_cl_adoc_label=>ty_mm.
    x = millimetres( item-x ).
    DATA y TYPE zabapdoc_cl_adoc_label=>ty_mm.
    y = millimetres( item-y ).
    DATA size TYPE zabapdoc_cl_adoc_label=>ty_mm.
    size = millimetres( item-size ).
    IF x < 0 OR y < 0 OR x >= width OR y >= height OR size <= 0 OR item-content IS INITIAL OR strlen( item-content ) > 500.
      RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = |Check position, size and content of row { row }. Write millimetres like 12.5.|.
    ENDIF.
    TRY.
        CASE item-kind.
          WHEN `TEXT`.
            label->text( x = x y = y height = size text = item-content ).
          WHEN `CODE128` OR `GS1_128` OR `EAN13`.
            label->barcode( type = item-kind x = x y = y height = size data = item-content ).
          WHEN `QR` OR `DATAMATRIX`.
            label->barcode( type = item-kind x = x y = y module = size data = item-content ).
          WHEN OTHERS.
            RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = |Unknown type { item-kind } in row { row }. Use TEXT, CODE128, GS1_128, EAN13, QR or DATAMATRIX.|.
        ENDCASE.
        DATA refused TYPE REF TO zabapdoc_cx_adoc_label_error.
      CATCH zabapdoc_cx_adoc_label_error INTO refused.
        " such as the content of a barcode: which of up to 80 rows it is
        RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error
          EXPORTING
            val      = |Row { row } is refused.|
            previous = refused.
    ENDTRY.
  ENDMETHOD.

  METHOD download.
    DATA uri TYPE string.
    uri = |data:{ mime };base64,{ z2ui5_cl_utk_util_context=>conv_encode_x_base64( content ) }|.
    DATA temp15 TYPE string_table.
    CLEAR temp15.
    INSERT uri INTO TABLE temp15.
    INSERT filename INTO TABLE temp15.
    client->follow_up_action( val   = z2ui5_if_client=>cs_event-download_b64_file
                              t_arg = temp15 ).
  ENDMETHOD.

  METHOD view_display.
    DATA view TYPE REF TO z2ui5_cl_ui5_view_builder.
    view = z2ui5_cl_ui5_view_builder=>factory( )->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns` v = `sap.m`
        )->a( n = `xmlns:mvc` v = `sap.ui.core.mvc`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:l` v = `sap.ui.layout`
        )->a( n = `displayBlock` v = `true`
        )->a( n = `height` v = `100%` ).
    DATA page TYPE REF TO z2ui5_cl_ui5_view_builder.
    page = view->ele( `Page`
        )->a( n = `title` v = `Label Editor`
        )->a( n = `showNavButton` b = client->check_app_prev_stack( )
        )->a( n = `navButtonPress` v = client->_event_nav_app_leave( ) ).
    DATA bar TYPE REF TO z2ui5_cl_ui5_view_builder.
    bar = page->ele( `subHeader` )->ele( `OverflowToolbar` ).
    bar->tag( `Button`
        )->a( n = `text` v = `Example`
        )->a( n = `press` v = client->_event( `EXAMPLE` )
        )->a( n = `icon` v = `sap-icon://education` ).
    bar->tag( `Button`
        )->a( n = `text` v = `ZPL`
        )->a( n = `press` v = client->_event( `ZPL` )
        )->a( n = `icon` v = `sap-icon://download` ).
    bar->tag( `Button`
        )->a( n = `text` v = `SVG source`
        )->a( n = `press` v = client->_event( `SVG` )
        )->a( n = `icon` v = `sap-icon://download` ).
    bar->tag( `ToolbarSpacer` ).
    bar->tag( `Button`
        )->a( n = `text` v = `Preview`
        )->a( n = `press` v = client->_event( `RUN` )
        )->a( n = `icon` v = `sap-icon://refresh`
        )->a( n = `type` v = `Emphasized` ).
    bar->tag( `Link` )->a( n = `text` v = `Studio` )->a( n = `href` v = `https://abap-documents.github.io/app-document-studio/` )->a( n = `target` v = `_blank` ).
    bar->tag( `Link` )->a( n = `text` v = `Docs` )->a( n = `href` v = `https://abap-documents.github.io/docs/` )->a( n = `target` v = `_blank` ).
    bar->tag( `Link` )->a( n = `text` v = `Layout grid` )->a( n = `href` v = `https://abap-documents.github.io/app-label-editor/tools.html` )->a( n = `target` v = `_blank` ).
    DATA body TYPE REF TO z2ui5_cl_ui5_view_builder.
    body = page->ele( `VBox`
        )->a( n = `class` v = `sapUiResponsiveContentPadding` ).
    body->tag( `MessageStrip`
        )->a( n = `text` v = client->_bind( mv_status )
        )->a( n = `type` v = client->_bind( mv_type )
        )->a( n = `showIcon` v = `true`
        )->a( n = `class` v = `sapUiSmallMarginBottom` ).
    DATA grid TYPE REF TO z2ui5_cl_ui5_view_builder.
    grid = body->ele( n = `Grid` ns = `l`
        )->a( n = `defaultSpan` v = `XL6 L6 M12 S12`
        )->a( n = `hSpacing` v = `1`
        )->a( n = `vSpacing` v = `1`
        )->a( n = `containerQuery` v = `true` ).
    DATA left TYPE REF TO z2ui5_cl_ui5_view_builder.
    left = grid->ele( `Panel`
        )->a( n = `headerText` v = `Media and elements` ).
    DATA right TYPE REF TO z2ui5_cl_ui5_view_builder.
    right = grid->ele( `Panel`
        )->a( n = `headerText` v = `Label preview` ).
    left->tag( `Label`
        )->a( n = `text` v = `Width (mm)`
        )->a( n = `labelFor` v = `width`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    left->tag( `Input`
        )->a( n = `id` v = `width`
        )->a( n = `value` v = client->_bind( mv_width ) ).
    left->tag( `Label`
        )->a( n = `text` v = `Height (mm)`
        )->a( n = `labelFor` v = `height`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    left->tag( `Input`
        )->a( n = `id` v = `height`
        )->a( n = `value` v = client->_bind( mv_height ) ).
    left->tag( `Label`
        )->a( n = `text` v = `Print resolution`
        )->a( n = `labelFor` v = `resolution`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    DATA picker TYPE REF TO z2ui5_cl_ui5_view_builder.
    picker = left->ele( `Select`
        )->a( n = `id` v = `resolution`
        )->a( n = `selectedKey` v = client->_bind( mv_dpm )
        )->a( n = `width` v = `100%` ).
    picker->tag( n = `Item` ns = `core`
        )->a( n = `key` v = `8`
        )->a( n = `text` v = `8 dots/mm (203 dpi)` ).
    picker->tag( n = `Item` ns = `core`
        )->a( n = `key` v = `12`
        )->a( n = `text` v = `12 dots/mm (305 dpi)` ).
    picker->tag( n = `Item` ns = `core`
        )->a( n = `key` v = `24`
        )->a( n = `text` v = `24 dots/mm (610 dpi)` ).
    left->tag( `TextArea` )->a( n = `value` v = client->_bind( mv_layout ) )->a( n = `placeholder` v = `Paste grid rows (kind, x, y, size, content separated by semicolons)` )->a( n = `width` v = `100%` ).
    left->tag( `Button` )->a( n = `text` v = `Replace from grid` )->a( n = `press` v = client->_event( `IMPORT` ) ).
    DATA tools TYPE REF TO z2ui5_cl_ui5_view_builder.
    tools = left->ele( `OverflowToolbar` ).
    tools->tag( `Button`
        )->a( n = `text` v = `Text`
        )->a( n = `press` v = client->_event( `TEXT` )
        )->a( n = `icon` v = `sap-icon://add` ).
    tools->tag( `Button`
        )->a( n = `text` v = `Code 128`
        )->a( n = `press` v = client->_event( `CODE128` )
        )->a( n = `icon` v = `sap-icon://bar-code` ).
    tools->tag( `Button`
        )->a( n = `text` v = `QR`
        )->a( n = `press` v = client->_event( `QR` )
        )->a( n = `icon` v = `sap-icon://add` ).
    tools->tag( `Button` )->a( n = `text` v = `GS1-128` )->a( n = `press` v = client->_event( `GS1_128` ) ).
    tools->tag( `Button` )->a( n = `text` v = `EAN-13` )->a( n = `press` v = client->_event( `EAN13` ) ).
    tools->tag( `Button` )->a( n = `text` v = `Data Matrix` )->a( n = `press` v = client->_event( `DATAMATRIX` ) ).
    tools->tag( `Button`
        )->a( n = `text` v = `Remove marked`
        )->a( n = `press` v = client->_event( `REMOVE` )
        )->a( n = `icon` v = `sap-icon://delete` ).
    left->tag( `Text`
        )->a( n = `text` v = `Coordinates from top left in mm. Size is height for text and bars, module width for QR and Data Matrix.` ).
    DATA list TYPE REF TO z2ui5_cl_ui5_view_builder.
    list = left->ele( `Table`
        )->a( n = `items` v = client->_bind( mt_elements )
        )->a( n = `noDataText` v = `No entries`
        )->a( n = `growing` v = `true`
        )->a( n = `growingThreshold` v = `30` ).
    DATA node TYPE REF TO z2ui5_cl_ui5_view_builder.
    node = list->ele( `columns` ).
    DATA cell TYPE REF TO z2ui5_cl_ui5_view_builder.
    cell = node->ele( `Column` ).
    cell->tag( `Text`
        )->a( n = `text` v = `Content` ).
    cell = node->ele( `Column`
        )->a( n = `width` v = `5.5rem`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin` v = `true` ).
    cell->tag( `Text`
        )->a( n = `text` v = `Type` ).
    cell = node->ele( `Column`
        )->a( n = `width` v = `4rem`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin` v = `true` ).
    cell->tag( `Text`
        )->a( n = `text` v = `X` ).
    cell = node->ele( `Column`
        )->a( n = `width` v = `4rem`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin` v = `true` ).
    cell->tag( `Text`
        )->a( n = `text` v = `Y` ).
    cell = node->ele( `Column`
        )->a( n = `width` v = `4.5rem`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin` v = `true` ).
    cell->tag( `Text`
        )->a( n = `text` v = `Size` ).
    cell = node->ele( `Column`
        )->a( n = `width` v = `4rem`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin` v = `true` ).
    cell->tag( `Text`
        )->a( n = `text` v = `Mark` ).
    node = list->ele( `items` ).
    cell = node->ele( `ColumnListItem` ).
    node = cell->ele( `cells` ).
    node->tag( `Input`
        )->a( n = `value` v = `{CONTENT}` ).
    node->tag( `Text`
        )->a( n = `text` v = `{KIND}` ).
    node->tag( `Input`
        )->a( n = `value` v = `{X}` ).
    node->tag( `Input`
        )->a( n = `value` v = `{Y}` ).
    node->tag( `Input`
        )->a( n = `value` v = `{SIZE}` ).
    node->tag( `CheckBox`
        )->a( n = `selected` v = `{MARKED}` ).
    right->tag( `Image`
        )->a( n = `src` v = client->_bind( mv_image )
        )->a( n = `width` v = `100%`
        )->a( n = `alt` v = `Label preview in millimetres`
        )->a( n = `decorative` v = `false`
        )->a( n = `densityAware` v = `false` ).
    right->tag( `Label`
        )->a( n = `text` v = `ZPL output`
        )->a( n = `labelFor` v = `zpl`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    right->tag( `TextArea`
        )->a( n = `id` v = `zpl`
        )->a( n = `value` v = client->_bind( mv_zpl )
        )->a( n = `width` v = `100%`
        )->a( n = `rows` v = `11`
        )->a( n = `editable` v = `false` ).

    client->view_display( view->stringify( ) ).
  ENDMETHOD.
ENDCLASS.
