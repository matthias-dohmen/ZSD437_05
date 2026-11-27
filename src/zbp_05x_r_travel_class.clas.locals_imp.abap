CLASS lhc_item DEFINITION INHERITING FROM cl_abap_behavior_handler.

  PRIVATE SECTION.

    METHODS zzvalidateClass FOR VALIDATE ON SAVE
       keys FOR Item~zzvalidateClass.

ENDCLASS.

CLASS lhc_item IMPLEMENTATION.

  METHOD zzvalidateClass.

    CONSTANTS c_area TYPE string VALUE `CLASS`.

    READ ENTITIES OF z05_r_travel IN LOCAL MODE
      ENTITY item
      FIELDS ( agencyid travelid ZZClassZ05 )
      WITH CORRESPONDING #( keys )
      RESULT DATA(items).

    LOOP AT items ASSIGNING FIELD-SYMBOL(<item>).

      APPEND VALUE #( %tky = <item>-%tky
                      %state_area = c_area
                     )
          TO reported-item.

      IF <item>-ZZClassZ05 IS INITIAL.

        APPEND VALUE #(  %tky = <item>-%tky )
            TO failed-item.

        APPEND VALUE #( %tky = <item>-%tky
                        %msg = NEW zcm_05_travel(
                                     zcm_05_travel=>field_empty
                                   )
                        %element-ZZClassZ05 = if_abap_behv=>mk-on
                        %state_area = c_area
                        %path-travel = CORRESPONDING #( <item> )
                       )
            TO reported-item.
      ELSE.

        SELECT SINGLE
          FROM /lrn/437_i_classstdvh
        FIELDS classid
         WHERE classid = @<item>-ZZClassZ05
          INTO @DATA(dummy).

        IF sy-subrc <> 0.

          APPEND VALUE #(  %tky = <item>-%tky )
              TO failed-item.

          APPEND VALUE #( %tky = <item>-%tky
                          %msg = NEW zcm_05_travel(
                                       textid   = zcm_05_travel=>class_not_exist
                                       classid  = <item>-ZZClassZ05
                                     )
                          %element-ZZClassZ05 = if_abap_behv=>mk-on
                          %state_area = c_area
                          %path-travel = CORRESPONDING #( <item> )
                         )
          TO reported-item.

        ENDIF.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.

CLASS lsc_Z05_R_TRAVEL DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.

    METHODS save_modified REDEFINITION.

    METHODS cleanup_finalize REDEFINITION.

ENDCLASS.

CLASS lsc_Z05_R_TRAVEL IMPLEMENTATION.

  METHOD save_modified.

    DATA(items) = update-item.
    APPEND LINES OF create-item TO items.

    LOOP AT items ASSIGNING FIELD-SYMBOL(<item>)
    WHERE %control-ZZClassZ05 = if_abap_behv=>mk-on.

      UPDATE z05_tritem
          SET zzclassz05 = @<item>-ZZClassZ05
          WHERE item_uuid = @<item>-ItemUuid.
    ENDLOOP.

  ENDMETHOD.

  METHOD cleanup_finalize.
  ENDMETHOD.

ENDCLASS.
