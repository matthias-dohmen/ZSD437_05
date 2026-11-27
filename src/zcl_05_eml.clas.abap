CLASS zcl_05_eml DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun .

    CONSTANTS c_agency_id TYPE /dmo/agency_id VALUE '070041'.
    CONSTANTS c_travel_id TYPE /dmo/travel_id VALUE '00004271'.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS zcl_05_eml IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.

    READ ENTITIES OF Z05_R_Travel    " --> Behavior Definition
                     ENTITY Travel   " --> Entity aus Behavior Definition
    ALL FIELDS WITH
      VALUE #( ( AgencyId = c_agency_id
                 TravelId = c_travel_id ) )
                 RESULT DATA(travels)
                 FAILED DATA(failed).

    IF failed IS NOT INITIAL.
      out->write( `Error retrieving the travel` ).
    ELSE.
      MODIFY ENTITIES OF Z05_R_Travel   " --> Behavior Definition
      ENTITY Travel                     " Entity aus Behavior Definition
      UPDATE FIELDS ( Description )
      WITH VALUE #(  (  AgencyId = c_agency_id
                        TravelId = c_travel_id
                        Description = 'My New Description'(MND) ) )
           FAILED failed.
    ENDIF.

    IF failed IS INITIAL.
      COMMIT ENTITIES.
      out->write( 'Description successfully updated'(DSU) ).
    ELSE.
      ROLLBACK ENTITIES.
      out->write( 'Error updating the description'(EUT) ).
    ENDIF.

  ENDMETHOD.
ENDCLASS.
