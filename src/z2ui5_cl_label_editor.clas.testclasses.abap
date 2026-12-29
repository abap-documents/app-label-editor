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
    DATA app TYPE REF TO z2ui5_cl_label_editor.
    CREATE OBJECT app TYPE z2ui5_cl_label_editor.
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
    DATA app TYPE REF TO z2ui5_cl_label_editor.
    CREATE OBJECT app TYPE z2ui5_cl_label_editor.
    app->example( ).
    app->mv_layout = |TEXT;4;4;5;Bin 04; shelf 2\r\n\r\nQR;50;10;0.5;4711\r\n|.
    app->import_rows( ).
    DATA rows LIKE app->mt_elements.
    rows = app->mt_elements.
    DATA temp1 LIKE rows.
    CLEAR temp1.
    DATA temp2 LIKE LINE OF temp1.
    temp2-kind = `TEXT`.
    temp2-x = `4`.
    temp2-y = `4`.
    temp2-size = `5`.
    temp2-content = `Bin 04; shelf 2`.
    INSERT temp2 INTO TABLE temp1.
    temp2-kind = `QR`.
    temp2-x = `50`.
    temp2-y = `10`.
    temp2-size = `0.5`.
    temp2-content = `4711`.
    INSERT temp2 INTO TABLE temp1.
    rows = temp1.
    cl_abap_unit_assert=>assert_equals( act = app->mt_elements exp = rows ).
    app->refresh( ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_zpl exp = `^XA*4711*^XZ*` ).
  ENDMETHOD.

  METHOD grid_without_rows.
    DATA app TYPE REF TO z2ui5_cl_label_editor.
    CREATE OBJECT app TYPE z2ui5_cl_label_editor.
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
    DATA app TYPE REF TO z2ui5_cl_label_editor.
    CREATE OBJECT app TYPE z2ui5_cl_label_editor.
    app->example( ).
    app->refresh( ).
    DATA before LIKE app->mt_elements.
    before = app->mt_elements.
    DATA zpl LIKE app->mv_zpl.
    zpl = app->mv_zpl.
    app->mv_layout = |TEXT;4;4;5;Good\n{ layout }|.
    TRY.
        app->import_rows( ).
        cl_abap_unit_assert=>fail( layout ).
        DATA error TYPE REF TO z2ui5_cx_utk_util_error.
      CATCH z2ui5_cx_utk_util_error INTO error.
        " the reason follows
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `The label is unchanged.+*` ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = app->mt_elements exp = before ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_zpl exp = zpl ).
  ENDMETHOD.

  METHOD unknown_type.
    DATA app TYPE REF TO z2ui5_cl_label_editor.
    CREATE OBJECT app TYPE z2ui5_cl_label_editor.
    app->example( ).
    DATA temp3 LIKE app->mt_elements.
    CLEAR temp3.
    DATA temp4 LIKE LINE OF temp3.
    temp4-kind = `TEXT`.
    temp4-x = `4`.
    temp4-y = `4`.
    temp4-size = `5`.
    temp4-content = `Bin 04`.
    INSERT temp4 INTO TABLE temp3.
    temp4-kind = `Text`.
    temp4-x = `4`.
    temp4-y = `14`.
    temp4-size = `5`.
    temp4-content = `Bin 05`.
    INSERT temp4 INTO TABLE temp3.
    app->mt_elements = temp3.
    TRY.
        app->refresh( ).
        cl_abap_unit_assert=>fail( ).
        DATA error TYPE REF TO z2ui5_cx_utk_util_error.
      CATCH z2ui5_cx_utk_util_error INTO error.
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `Unknown type Text in row 2*` ).
    ENDTRY.
  ENDMETHOD.

  METHOD message_names_row.
    " Content a barcode refuses, a comma and a text that is no number: the message says which row it is.
    DATA temp5 TYPE z2ui5_cl_label_editor=>ty_element.
    CLEAR temp5.
    temp5-kind = `EAN13`.
    temp5-x = `4`.
    temp5-y = `14`.
    temp5-size = `5`.
    temp5-content = `Bin 05`.
    assert_row_named( temp5 ).
    DATA temp6 TYPE z2ui5_cl_label_editor=>ty_element.
    CLEAR temp6.
    temp6-kind = `TEXT`.
    temp6-x = `4,5`.
    temp6-y = `14`.
    temp6-size = `5`.
    temp6-content = `Bin 05`.
    assert_row_named( temp6 ).
    DATA temp7 TYPE z2ui5_cl_label_editor=>ty_element.
    CLEAR temp7.
    temp7-kind = `TEXT`.
    temp7-x = `4`.
    temp7-y = ``.
    temp7-size = `5`.
    temp7-content = `Bin 05`.
    assert_row_named( temp7 ).
    DATA temp8 TYPE z2ui5_cl_label_editor=>ty_element.
    CLEAR temp8.
    temp8-kind = `TEXT`.
    temp8-x = `4`.
    temp8-y = `14`.
    temp8-size = `large`.
    temp8-content = `Bin 05`.
    assert_row_named( temp8 ).
  ENDMETHOD.

  METHOD assert_row_named.
    DATA app TYPE REF TO z2ui5_cl_label_editor.
    CREATE OBJECT app TYPE z2ui5_cl_label_editor.
    app->example( ).
    DATA temp9 LIKE app->mt_elements.
    CLEAR temp9.
    DATA temp10 LIKE LINE OF temp9.
    temp10-kind = `TEXT`.
    temp10-x = `4.5`.
    temp10-y = `4`.
    temp10-size = `5`.
    temp10-content = `Bin 04`.
    INSERT temp10 INTO TABLE temp9.
    INSERT element INTO TABLE temp9.
    app->mt_elements = temp9.
    TRY.
        app->refresh( ).
        cl_abap_unit_assert=>fail( ).
        DATA error TYPE REF TO z2ui5_cx_utk_util_error.
      CATCH z2ui5_cx_utk_util_error INTO error.
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*row 2*` ).
    ENDTRY.
  ENDMETHOD.

  METHOD width_with_comma.
    DATA app TYPE REF TO z2ui5_cl_label_editor.
    CREATE OBJECT app TYPE z2ui5_cl_label_editor.
    app->example( ).
    app->mv_width = `62,5`.
    TRY.
        app->refresh( ).
        cl_abap_unit_assert=>fail( ).
        DATA error TYPE REF TO z2ui5_cx_utk_util_error.
      CATCH z2ui5_cx_utk_util_error INTO error.
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*like 62.5*` ).
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
