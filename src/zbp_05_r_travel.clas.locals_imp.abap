CLASS lsc_z05_r_travel DEFINITION INHERITING FROM cl_abap_behavior_saver.

  PROTECTED SECTION.

*   METHODS cleanup_finalize REDEFINITION.
    METHODS save_modified REDEFINITION.


  PRIVATE SECTION.
    METHODS map_message IMPORTING i_msg        TYPE symsg
                        RETURNING VALUE(r_msg) TYPE REF TO if_abap_behv_message.

ENDCLASS.

CLASS lsc_z05_r_travel IMPLEMENTATION.

*  METHOD cleanup_finalize.
*  ENDMETHOD.

  METHOD save_modified.

    DATA(model) = NEW zcl_05_tritem( i_table_name = 'Z05_TRITEM' ).

    LOOP AT delete-item ASSIGNING FIELD-SYMBOL(<item_d>).

      " With message handling
      DATA(msg_d) = model->delete_item( i_uuid = <item_d>-itemuuid ).

      IF msg_d IS NOT INITIAL.
        APPEND VALUE #( %tky-itemuuid = <item_d>-itemuuid
                        %msg = map_message( msg_d )
                      )
            TO reported-item.
      ENDIF.
    ENDLOOP.

    LOOP AT create-item ASSIGNING FIELD-SYMBOL(<item_c>).
      DATA(msg_c) = model->create_item(
                       i_item = CORRESPONDING #( <item_c> MAPPING FROM ENTITY )
                    ).

      IF msg_c IS NOT INITIAL.
        APPEND VALUE #( %tky-itemuuid = <item_c>-itemuuid
                        %msg = map_message( msg_c )
                      )
            TO reported-item.
      ENDIF.
    ENDLOOP.

    LOOP AT update-item ASSIGNING FIELD-SYMBOL(<item_u>).
      DATA(msg_u) = model->update_item(
               i_item  = CORRESPONDING #( <item_u> MAPPING FROM ENTITY )
               i_itemx = CORRESPONDING #( <item_u> MAPPING FROM ENTITY
                                                   USING CONTROL )
             ).

      IF msg_u IS NOT INITIAL.
        APPEND VALUE #( %tky-itemuuid = <item_u>-itemuuid
                        %msg = map_message( msg_u )
                      )
            TO reported-item.
      ENDIF.
    ENDLOOP.

    IF create-travel IS NOT INITIAL.
      DATA event_in TYPE TABLE FOR EVENT Z05_R_Travel~TravelCreated.

*      RAISE ENTITY EVENT Z05_R_Travel~TravelCreated
*          FROM CORRESPONDING #( create-travel ) .

      LOOP AT create-travel ASSIGNING FIELD-SYMBOL(<new_travel>).
        APPEND VALUE #( AgencyId = <new_travel>-AgencyId
                        TravelId = <new_travel>-TravelId
                        origin = 'Z05_R_TRAVEL P' )
            TO event_in.
      ENDLOOP.

      RAISE ENTITY EVENT Z05_R_Travel~TravelCreated
          FROM event_in.

    ENDIF.

  ENDMETHOD.

  METHOD map_message.
    DATA(severity) = SWITCH #( i_msg-msgty
        WHEN 'S' THEN if_abap_behv_message=>severity-success
        WHEN 'I' THEN if_abap_behv_message=>severity-information
        WHEN 'W' THEN if_abap_behv_message=>severity-warning
        WHEN 'E' THEN if_abap_behv_message=>severity-error
        ELSE if_abap_behv_message=>severity-none ).

    r_msg = new_message(
        id = i_msg-msgid
        number = i_msg-msgno
        severity = severity
        v1 = i_msg-msgv1
        v2 = i_msg-msgv2
        v3 = i_msg-msgv3
        v4 = i_msg-msgv4 ).

  ENDMETHOD.

ENDCLASS.

CLASS lhc_Travel DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    CONSTANTS: con_status_c TYPE c LENGTH 1 VALUE 'C',
               con_act_chg  TYPE activ_auth VALUE '02'.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      keys REQUEST requested_authorizations FOR Travel RESULT result.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      REQUEST requested_authorizations FOR Travel RESULT result.

    METHODS cancel_travel FOR MODIFY
      IMPORTING keys FOR ACTION Travel~cancel_travel.

    METHODS issue_message FOR MODIFY
      IMPORTING keys FOR ACTION Travel~issue_message.

    METHODS validate_customer FOR VALIDATE ON SAVE
       keys FOR Travel~validate_customer.

    METHODS validate_description FOR VALIDATE ON SAVE
       keys FOR Travel~validate_description.

    METHODS validateBeginDate FOR VALIDATE ON SAVE
       keys FOR Travel~validateBeginDate.

    METHODS validateDateSequence FOR VALIDATE ON SAVE
       keys FOR Travel~validateDateSequence.

    METHODS validateEndDate FOR VALIDATE ON SAVE
       keys FOR Travel~validateEndDate.

    METHODS determineStatus FOR DETERMINE ON MODIFY
       keys FOR Travel~determineStatus.

    METHODS get_instance_features FOR INSTANCE FEATURES
      keys REQUEST requested_features FOR Travel RESULT result.

    METHODS get_global_features FOR GLOBAL FEATURES
      REQUEST requested_features FOR travel RESULT result.

    METHODS determineduration FOR DETERMINE ON SAVE
       keys FOR travel~determineduration.

    METHODS earlynumbering_create FOR NUMBERING
       entities FOR CREATE Travel.

ENDCLASS.

CLASS lhc_Travel IMPLEMENTATION.

  METHOD get_instance_authorizations.

    result = CORRESPONDING #( keys ).

    LOOP AT result ASSIGNING FIELD-SYMBOL(<result>).

      DATA(rc) = /lrn/cl_s4d437_model=>authority_check(  i_actvt = con_act_chg i_agencyid = <result>-AgencyId ).
      IF rc = 0.
        <result>-%action-cancel_travel = if_abap_behv=>auth-allowed.
        <result>-%update = if_abap_behv=>auth-allowed.
        <result>-%delete = if_abap_behv=>auth-allowed.
      ELSE.
        <result>-%action-cancel_travel = if_abap_behv=>auth-unauthorized.
        <result>-%update = if_abap_behv=>auth-unauthorized.
        <result>-%delete = if_abap_behv=>auth-unauthorized.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_global_authorizations.
  ENDMETHOD.

  METHOD cancel_travel.

    READ ENTITIES OF Z05_R_Travel IN LOCAL MODE
      ENTITY Travel
      ALL FIELDS
      WITH CORRESPONDING #( keys ) RESULT DATA(travels).

    LOOP AT travels ASSIGNING FIELD-SYMBOL(<travel>).

      IF <travel>-Status <> con_status_c .
        MODIFY ENTITIES OF Z05_R_Travel IN LOCAL MODE
            ENTITY Travel
            UPDATE
            FIELDS (  Status )
            WITH VALUE #( (  %tky = <travel>-%tky
                           status = con_status_c  ) ).
      ELSE.
        APPEND VALUE #( %tky = <travel>-%tky ) TO failed-travel.
        APPEND VALUE #( %tky = <travel>-%tky %msg = NEW zcm_05_travel( textid = zcm_05_travel=>already_canceled ) )
        TO reported-travel. " Tabelle Reported existiert automatisch !!!
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD issue_message.
  ENDMETHOD.

  METHOD validate_customer.

    CONSTANTS c_area TYPE string VALUE `CUST`.

    READ ENTITIES OF Z05_R_Travel IN LOCAL MODE
          ENTITY Travel
          FIELDS ( CustomerId )
          WITH CORRESPONDING #( keys ) RESULT DATA(travels).

    LOOP AT travels ASSIGNING FIELD-SYMBOL(<travel>).

      APPEND VALUE #( %tky = <travel>-%tky %state_area = c_area ) TO reported-travel.

      IF <travel>-CustomerId IS INITIAL.
        APPEND VALUE #( %tky = <travel>-%tky ) TO failed-travel.
        APPEND VALUE #( %tky = <travel>-%tky %msg = NEW /lrn/cm_s4d437( /lrn/cm_s4d437=>field_empty )
        %element-CustomerId = if_abap_behv=>mk-on
        %state_area = c_area
         ) TO reported-travel.
      ELSE.
        SELECT SINGLE FROM /dmo/i_customer
            FIELDS CustomerID
            WHERE CustomerID = @<travel>-CustomerId INTO @DATA(dummy) PRIVILEGED ACCESS..
        IF sy-subrc <> 0.
          APPEND VALUE #( %tky = <travel>-%tky ) TO failed-travel.

          APPEND VALUE #( %tky = <travel>-%tky %msg = NEW zcm_05_travel( textid = zcm_05_travel=>customer_not_exist severity =  zcm_05_travel=>if_abap_behv_message~severity-error customerid = <travel>-CustomerId )
          %element-CustomerId = if_abap_behv=>mk-on
          %state_area = c_area ) TO reported-travel.
        ENDIF.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD validate_description.

    CONSTANTS c_area TYPE string VALUE `DESC`.

    READ ENTITIES OF Z05_R_Travel IN LOCAL MODE
          ENTITY Travel
          FIELDS ( Description )
          WITH CORRESPONDING #( keys ) RESULT DATA(travels).

    LOOP AT travels ASSIGNING FIELD-SYMBOL(<travel>).

      APPEND VALUE #( %tky = <travel>-%tky %state_area = c_area ) TO reported-travel.

      IF <travel>-Description IS INITIAL.
        APPEND VALUE #( %tky = <travel>-%tky  ) TO failed-travel.

        APPEND VALUE #( %tky = <travel>-%tky %msg = NEW zcm_05_travel( zcm_05_travel=>field_empty )
                       %element-Description = if_abap_behv=>mk-on
                       %state_area = c_area  )
        TO reported-travel.

      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD validateBeginDate.

    CONSTANTS c_area TYPE string VALUE `BEGDATE`.

    READ ENTITIES OF Z05_R_Travel IN LOCAL MODE
       ENTITY travel
       FIELDS ( begindate )
       WITH CORRESPONDING #( keys )
       RESULT DATA(travels).

    LOOP AT travels ASSIGNING FIELD-SYMBOL(<travel>).

      APPEND VALUE #( %tky = <travel>-%tky %state_area = c_area ) TO reported-travel.

      IF <travel>-begindate IS INITIAL.

        APPEND VALUE #(  %tky = <travel>-%tky )
            TO failed-travel.

        APPEND VALUE #( %tky = <travel>-%tky
                        %msg = NEW zcm_05_travel(
                                   zcm_05_travel=>field_empty )
                        %element-begindate = if_abap_behv=>mk-on
                        %state_area = c_area
                       )
            TO reported-travel.
      ELSEIF <travel>-begindate < cl_abap_context_info=>get_system_date(  ).

        APPEND VALUE #(  %tky = <travel>-%tky )
            TO failed-travel.

        APPEND VALUE #( %tky = <travel>-%tky
                        %msg = NEW zcm_05_travel(
                                     textid     = zcm_05_travel=>begin_date_past
                                   )
                        %element-begindate = if_abap_behv=>mk-on
                        %state_area = c_area
                       )
        TO reported-travel.

      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD validateDateSequence.

    CONSTANTS c_area TYPE string VALUE `SEQUENCE`.

    READ ENTITIES OF Z05_R_Travel IN LOCAL MODE
        ENTITY travel
        FIELDS ( begindate enddate )
        WITH CORRESPONDING #( keys )
        RESULT DATA(travels).

    LOOP AT travels ASSIGNING FIELD-SYMBOL(<travel>).
      APPEND VALUE #( %tky = <travel>-%tky %state_area = c_area ) TO reported-travel.
      IF <travel>-enddate < <travel>-begindate.
        APPEND VALUE #(  %tky = <travel>-%tky )
           TO failed-travel.
        APPEND VALUE #( %tky = <travel>-%tky
                        %msg = NEW zcm_05_travel(
                                     zcm_05_travel=>dates_wrong_sequence
                                   )
                    %element = VALUE #(
                                     begindate = if_abap_behv=>mk-on
                                     enddate   = if_abap_behv=>mk-on
                                )
                                %state_area = c_area
                       )
             TO reported-travel.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD validateEndDate.

    CONSTANTS c_area TYPE string VALUE `ENDDATE`.

    READ ENTITIES OF Z05_R_Travel IN LOCAL MODE
      ENTITY travel
      FIELDS ( enddate )
      WITH CORRESPONDING #( keys )
      RESULT DATA(travels).

    LOOP AT travels ASSIGNING FIELD-SYMBOL(<travel>).
      APPEND VALUE #( %tky = <travel>-%tky %state_area = c_area ) TO reported-travel.
      IF <travel>-enddate IS INITIAL.

        APPEND VALUE #(  %tky = <travel>-%tky )
            TO failed-travel.

        APPEND VALUE #( %tky = <travel>-%tky
                        %msg = NEW zcm_05_travel(
                                     zcm_05_travel=>field_empty
                                   )
                        %element-enddate = if_abap_behv=>mk-on
                        %state_area = c_area
                       )
            TO reported-travel.
      ELSEIF <travel>-enddate < cl_abap_context_info=>get_system_date(  ).

        APPEND VALUE #(  %tky = <travel>-%tky )
            TO failed-travel.

        APPEND VALUE #( %tky = <travel>-%tky
                        %msg = NEW zcm_05_travel(
                                     textid     = zcm_05_travel=>end_date_past
                                   )
                        %element-enddate = if_abap_behv=>mk-on
                        %state_area = c_area
                       )
        TO reported-travel.

      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD earlynumbering_create.

    mapped-travel = CORRESPONDING #( entities ).

    LOOP AT mapped-travel ASSIGNING FIELD-SYMBOL(<mapping>).
      <mapping>-agencyid = /lrn/cl_s4d437_model=>get_agency_by_user(  ).
      <mapping>-travelid = /lrn/cl_s4d437_model=>get_next_travelid( ).
    ENDLOOP.

  ENDMETHOD.

  METHOD determineStatus.

    READ ENTITIES OF Z05_R_Travel IN LOCAL MODE
        ENTITY Travel
        FIELDS ( Status )
        WITH CORRESPONDING #(  keys )
        RESULT DATA(travels).

    DELETE travels WHERE status IS NOT INITIAL.

    IF lines( travels ) > 0.

      MODIFY ENTITIES OF Z05_R_Travel IN LOCAL MODE
         ENTITY Travel
         UPDATE FIELDS (  Status )
         WITH VALUE #(  FOR key IN Travels ( %tky = key-%tky Status = 'N' ) )
         REPORTED DATA(update_reported).

      reported = CORRESPONDING #( DEEP update_reported ).

    ENDIF.

  ENDMETHOD.

  METHOD get_instance_features.

    READ ENTITIES OF Z05_R_Travel IN LOCAL MODE
        ENTITY travel
        FIELDS ( status begindate enddate )
        WITH CORRESPONDING #( keys )
        RESULT DATA(travels).

    LOOP AT travels ASSIGNING FIELD-SYMBOL(<travel>).

      APPEND CORRESPONDING #( <travel> ) TO result
                 ASSIGNING FIELD-SYMBOL(<result>).

      IF <travel>-%is_draft = if_abap_behv=>mk-on. " Special Handling for Drafts
        " Try to Read BeginDate and EndDate from active instance
        READ ENTITIES OF Z05_R_Travel IN LOCAL MODE
        ENTITY travel
          FIELDS ( begindate enddate )
          WITH VALUE #( ( %key = <travel>-%key
                          %is_draft = if_abap_behv=>mk-off   "optional
                      ) )
          RESULT DATA(travels_activ).

        IF travels_activ IS NOT INITIAL.
          " edit draft (active instance exists)
          " use BeginDate and EndDate in active instance for feature control
          <travel>-begindate = travels_activ[ 1 ]-begindate.
          <travel>-enddate   = travels_activ[ 1 ]-enddate.
        ELSE.
          " new draft - use initial values for feature control.
          CLEAR <travel>-begindate.
          CLEAR <travel>-enddate.
        ENDIF.
      ENDIF.

      " Special Handling for Edit Drafts (ChangedBy not initial)
      IF <travel>-%is_draft IS NOT INITIAL AND <travel>-ChangedBy IS NOT INITIAL.
        " Read BeginDate and EndDate from active instance
        READ ENTITIES OF Z05_R_Travel IN LOCAL MODE
        ENTITY travel
          FIELDS ( begindate enddate )
          WITH VALUE #( ( %key = <travel>-%key ) )
          RESULT DATA(travels_activ_2).
        IF travels_activ IS NOT INITIAL.
          " use BeginDate and EndDate of active instance for feature control
          <travel>-begindate = travels_activ_2[ 1 ]-begindate.
          <travel>-enddate   = travels_activ_2[ 1 ]-enddate.
        ENDIF.
      ENDIF.

      IF <travel>-status = con_status_c OR
         ( <travel>-enddate IS NOT INITIAL AND
           <travel>-enddate < cl_abap_context_info=>get_system_date( )
         )
        OR
        ( <travel>-BeginDate IS NOT INITIAL AND
           <travel>-BeginDate < cl_abap_context_info=>get_system_date( )
         ).

        <result>-%update               = if_abap_behv=>fc-o-disabled.
        <result>-%delete               = if_abap_behv=>fc-o-disabled.
        <result>-%action-cancel_travel = if_abap_behv=>fc-o-disabled.
      ELSE.
        <result>-%update               = if_abap_behv=>fc-o-enabled.
        <result>-%delete               = if_abap_behv=>fc-o-disabled.
        <result>-%action-cancel_travel = if_abap_behv=>fc-o-enabled.
      ENDIF.

      IF <travel>-begindate IS NOT INITIAL AND
         <travel>-begindate < cl_abap_context_info=>get_system_date( ).
        <result>-%field-customerid = if_abap_behv=>fc-f-read_only.
        <result>-%field-begindate  = if_abap_behv=>fc-f-read_only.
      ELSE.
        <result>-%field-customerid = if_abap_behv=>fc-f-mandatory.
        <result>-%field-begindate  = if_abap_behv=>fc-f-mandatory.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD get_global_features.

  ENDMETHOD.

  METHOD determineDuration.

    READ ENTITIES OF Z05_R_Travel IN LOCAL MODE
      ENTITY Travel FIELDS ( BeginDate EndDate ) WITH CORRESPONDING #( keys )
      RESULT DATA(travels).

    LOOP AT travels ASSIGNING FIELD-SYMBOL(<travel>).
      <travel>-Duration = <travel>-EndDate - <travel>-BeginDate.
    ENDLOOP.

    MODIFY ENTITIES OF Z05_R_Travel IN LOCAL MODE
    ENTITY Travel
        UPDATE FIELDS ( Duration )
        WITH CORRESPONDING #( travels ).

  ENDMETHOD.

ENDCLASS.

CLASS lhc_item DEFINITION INHERITING FROM cl_abap_behavior_handler.

  PRIVATE SECTION.

    METHODS determineTravelDates FOR DETERMINE ON SAVE
       keys FOR Item~determineTravelDates.

    METHODS validateFlightDate FOR VALIDATE ON SAVE
       keys FOR Item~validateFlightDate.

ENDCLASS.

CLASS lhc_item IMPLEMENTATION.

  METHOD determineTravelDates.

    READ ENTITIES OF Z05_R_Travel IN LOCAL MODE
      ENTITY Item FIELDS ( FlightDate )
      WITH CORRESPONDING #( keys ) RESULT DATA(items)

    BY \_Travel
      FIELDS ( BeginDate EndDate )
      WITH CORRESPONDING #( keys ) RESULT DATA(travels) LINK DATA(link).

    LOOP AT items ASSIGNING FIELD-SYMBOL(<item>).

      ASSIGN travels[ KEY id %tky = link[ KEY id source-%tky = <item>-%tky ]-target-%tky ] TO FIELD-SYMBOL(<travel>).

      " Alternativ >>>
      "  READ TABLE travels ASSIGNING FIELD-SYMBOL(<travel>)
      "  WITH KEY %tky = link[ source-%tky = <item>-%tky ]-target-%tky.
      " Alternativ <<<

      IF <travel>-EndDate < <item>-FlightDate.
        <travel>-EndDate = <item>-FlightDate.
      ENDIF.

      IF <item>-FlightDate > cl_abap_context_info=>get_system_date( ) AND <item>-FlightDate < <travel>-BeginDate.
        <travel>-BeginDate = <item>-FlightDate.
      ENDIF.

      MODIFY ENTITIES OF Z05_R_Travel IN LOCAL MODE
          ENTITY Travel
      UPDATE FIELDS ( BeginDate EndDate ) WITH CORRESPONDING #( travels ).

    ENDLOOP.
  ENDMETHOD.

  METHOD validateFlightDate.

    CONSTANTS c_area TYPE string VALUE `FLIGHTDATE`.

    READ ENTITIES OF Z05_R_Travel IN LOCAL MODE
        ENTITY Item FIELDS ( AgencyId TravelId FlightDate ) WITH CORRESPONDING #( keys )
        RESULT DATA(items).

    LOOP AT items ASSIGNING FIELD-SYMBOL(<item>).

      APPEND VALUE #( %tky = <item>-%tky %state_area = c_area ) TO reported-item.

      IF <item>-FlightDate IS INITIAL.
        APPEND VALUE #( %tky = <item>-%tky ) TO failed-item.

        APPEND VALUE #( %tky = <item>-%tky %msg = NEW zcm_05_travel( zcm_05_travel=>field_empty )
        %element-FlightDate = if_abap_behv=>mk-on
        %state_area = c_area
        %path-travel = CORRESPONDING #( <item> ) ) TO reported-item.
      ELSEIF <item>-FlightDate < cl_abap_context_info=>get_system_date( ).
        APPEND VALUE #( %tky = <item>-%tky ) TO failed-item.

        APPEND VALUE #( %tky = <item>-%tky %msg = NEW zcm_05_travel( zcm_05_travel=>flight_date_past )
        %element-FlightDate = if_abap_behv=>mk-on
        %state_area = c_area
        %path-travel = CORRESPONDING #( <item> ) ) TO reported-item.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
