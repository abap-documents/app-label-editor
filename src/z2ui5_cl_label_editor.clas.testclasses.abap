CLASS ltcl_app DEFINITION DEFERRED.
CLASS z2ui5_cl_label_editor DEFINITION LOCAL FRIENDS ltcl_app.

CLASS ltcl_app DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS example FOR TESTING.
    METHODS grid_rows FOR TESTING.
    METHODS grid_without_rows FOR TESTING.
    METHODS grid_refused FOR TESTING.
    METHODS unknown_type FOR TESTING.
    METHODS message_names_row FOR TESTING.
    METHODS width_with_comma FOR TESTING.
    METHODS assert_row_named IMPORTING element TYPE z2ui5_cl_label_editor=>ty_element.
    METHODS assert_refused IMPORTING layout TYPE string.
ENDCLASS.

CLASS ltcl_app IMPLEMENTATION.
  METHOD example.
    DATA(app) = NEW z2ui5_cl_label_editor( ).
    app->example( ).
    app->mv_type = `Success`.
    app->refresh( ).
    cl_abap_unit_assert=>assert_not_initial( app->mv_status ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_zpl exp = `^XA*47110086*^XZ*` ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_svg exp = `*<svg*` ).
    app->mv_width = `10`.
    TRY.
        app->refresh( ).
        cl_abap_unit_assert=>fail( ).
      CATCH z2ui5_cx_utk_util_error.
        RETURN.
    ENDTRY.
  ENDMETHOD.

  METHOD grid_rows.
    " rows with CRLF and a blank line, as a text file on Windows holds them
    DATA(app) = NEW z2ui5_cl_label_editor( ).
    app->example( ).
    app->mv_layout = |TEXT;4;4;5;Bin 04; shelf 2\r\n\r\nQR;50;10;0.5;4711\r\n|.
    app->import_rows( ).
    DATA(rows) = app->mt_elements.
    rows = VALUE #( ( kind = `TEXT` x = `4` y = `4` size = `5` content = `Bin 04; shelf 2` )
                    ( kind = `QR` x = `50` y = `10` size = `0.5` content = `4711` ) ).
    cl_abap_unit_assert=>assert_equals( act = app->mt_elements exp = rows ).
    app->refresh( ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_zpl exp = `^XA*4711*^XZ*` ).
  ENDMETHOD.

  METHOD grid_without_rows.
    DATA(app) = NEW z2ui5_cl_label_editor( ).
    app->example( ).
    app->mv_layout = |\r\n|.
    TRY.
        app->import_rows( ).
        cl_abap_unit_assert=>fail( ).
      CATCH z2ui5_cx_utk_util_error.
        cl_abap_unit_assert=>assert_equals( act = lines( app->mt_elements ) exp = 4 ).
    ENDTRY.
  ENDMETHOD.

  METHOD grid_refused.
    " text from elsewhere, a position that is no number, an anchor outside, content the barcode refuses
    assert_refused( `Dear customer` ).
    assert_refused( `TEXT;a;4;5;Bin` ).
    assert_refused( `TEXT;4;400;5;Bin` ).
    assert_refused( `EAN13;4;4;5;Bin` ).
  ENDMETHOD.

  METHOD assert_refused.
    DATA(app) = NEW z2ui5_cl_label_editor( ).
    app->example( ).
    app->refresh( ).
    DATA(before) = app->mt_elements.
    DATA(zpl) = app->mv_zpl.
    app->mv_layout = |TEXT;4;4;5;Good\n{ layout }|.
    TRY.
        app->import_rows( ).
        cl_abap_unit_assert=>fail( layout ).
      CATCH z2ui5_cx_utk_util_error INTO DATA(error).
        " the reason follows
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `The label is unchanged.+*` ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = app->mt_elements exp = before ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_zpl exp = zpl ).
  ENDMETHOD.

  METHOD unknown_type.
    DATA(app) = NEW z2ui5_cl_label_editor( ).
    app->example( ).
    app->mt_elements = VALUE #( ( kind = `TEXT` x = `4` y = `4` size = `5` content = `Bin 04` )
                                ( kind = `Text` x = `4` y = `14` size = `5` content = `Bin 05` ) ).
    TRY.
        app->refresh( ).
        cl_abap_unit_assert=>fail( ).
      CATCH z2ui5_cx_utk_util_error INTO DATA(error).
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `Unknown type Text in row 2*` ).
    ENDTRY.
  ENDMETHOD.

  METHOD message_names_row.
    " Content a barcode refuses, a comma and a text that is no number: the message says which row it is.
    assert_row_named( VALUE #( kind = `EAN13` x = `4` y = `14` size = `5` content = `Bin 05` ) ).
    assert_row_named( VALUE #( kind = `TEXT` x = `4,5` y = `14` size = `5` content = `Bin 05` ) ).
    assert_row_named( VALUE #( kind = `TEXT` x = `4` y = `` size = `5` content = `Bin 05` ) ).
    assert_row_named( VALUE #( kind = `TEXT` x = `4` y = `14` size = `large` content = `Bin 05` ) ).
  ENDMETHOD.

  METHOD assert_row_named.
    DATA(app) = NEW z2ui5_cl_label_editor( ).
    app->example( ).
    app->mt_elements = VALUE #( ( kind = `TEXT` x = `4.5` y = `4` size = `5` content = `Bin 04` ) ( element ) ).
    TRY.
        app->refresh( ).
        cl_abap_unit_assert=>fail( ).
      CATCH z2ui5_cx_utk_util_error INTO DATA(error).
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*row 2*` ).
    ENDTRY.
  ENDMETHOD.

  METHOD width_with_comma.
    DATA(app) = NEW z2ui5_cl_label_editor( ).
    app->example( ).
    app->mv_width = `62,5`.
    TRY.
        app->refresh( ).
        cl_abap_unit_assert=>fail( ).
      CATCH z2ui5_cx_utk_util_error INTO DATA(error).
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*like 62.5*` ).
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
