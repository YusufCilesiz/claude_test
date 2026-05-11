**********************************************************************
* Behavior Pool — Lokal Handler Sınıfları
* RAP managed scenario, Z_R_Visit + Z_R_VisitNote
*
* Not: Managed scenario'da save işlemini framework yönetir.
* @Semantics.user.createdBy/lastChangedBy ve
* @Semantics.systemDateTime.createdAt/lastChangedAt CDS view'da
* tanımlı olduğu için admin alanları otomatik dolar.
**********************************************************************

CLASS lhc_visit DEFINITION INHERITING FROM cl_abap_behavior_handler.

  PRIVATE SECTION.

    CONSTANTS:
      BEGIN OF status,
        open      TYPE c LENGTH 10 VALUE 'OPEN',
        completed TYPE c LENGTH 10 VALUE 'COMPLETED',
        cancelled TYPE c LENGTH 10 VALUE 'CANCELLED',
      END OF status.

    METHODS:

      get_instance_authorizations FOR INSTANCE AUTHORIZATION
        IMPORTING keys REQUEST requested_authorizations FOR Visit
                  RESULT result,

      get_instance_features FOR INSTANCE FEATURES
        IMPORTING keys REQUEST requested_features FOR Visit
                  RESULT result,

      setInitialValues FOR DETERMINE ON MODIFY
        IMPORTING keys FOR Visit~setInitialValues,

      validateCustomer FOR VALIDATE ON SAVE
        IMPORTING keys FOR Visit~validateCustomer,

      validateVisitDate FOR VALIDATE ON SAVE
        IMPORTING keys FOR Visit~validateVisitDate,

      validateOutcome FOR VALIDATE ON SAVE
        IMPORTING keys FOR Visit~validateOutcome,

      Complete FOR MODIFY
        IMPORTING keys FOR ACTION Visit~Complete RESULT result,

      Cancel FOR MODIFY
        IMPORTING keys FOR ACTION Visit~Cancel RESULT result.

ENDCLASS.


CLASS lhc_visit IMPLEMENTATION.

**********************************************************************
* Instance authorization — yalnızca kendi ziyaretlerini düzenle/sil
**********************************************************************
  METHOD get_instance_authorizations.

    READ ENTITIES OF z_r_visit IN LOCAL MODE
      ENTITY Visit
        FIELDS ( SalesRep )
        WITH CORRESPONDING #( keys )
      RESULT DATA(visits).

    LOOP AT visits INTO DATA(visit).
      DATA(is_owner) = xsdbool( visit-SalesRep IS INITIAL
                             OR visit-SalesRep = sy-uname ).

      DATA(auth_value) = COND #(
        WHEN is_owner = abap_true
        THEN if_abap_behv=>auth-allowed
        ELSE if_abap_behv=>auth-unauthorized ).

      APPEND VALUE #(
        %tky               = visit-%tky
        %update            = auth_value
        %delete            = auth_value
        %action-Complete   = auth_value
        %action-Cancel     = auth_value
        %assoc-_Note       = auth_value
      ) TO result.
    ENDLOOP.

  ENDMETHOD.


**********************************************************************
* Instance features — Complete/Cancel sadece OPEN durumunda aktif
**********************************************************************
  METHOD get_instance_features.

    READ ENTITIES OF z_r_visit IN LOCAL MODE
      ENTITY Visit
        FIELDS ( Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(visits).

    result = VALUE #(
      FOR v IN visits (
        %tky              = v-%tky
        %action-Complete  = COND #( WHEN v-Status = status-open
                                    THEN if_abap_behv=>fc-o-enabled
                                    ELSE if_abap_behv=>fc-o-disabled )
        %action-Cancel    = COND #( WHEN v-Status = status-open
                                    THEN if_abap_behv=>fc-o-enabled
                                    ELSE if_abap_behv=>fc-o-disabled )
      ) ).

  ENDMETHOD.


**********************************************************************
* Determination — create'te SalesRep ve Status default değer
**********************************************************************
  METHOD setInitialValues.

    READ ENTITIES OF z_r_visit IN LOCAL MODE
      ENTITY Visit
        FIELDS ( SalesRep Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(visits).

    DATA updates LIKE visits.

    LOOP AT visits INTO DATA(visit).
      IF visit-SalesRep IS INITIAL OR visit-Status IS INITIAL.
        APPEND VALUE #(
          %tky     = visit-%tky
          SalesRep = COND #( WHEN visit-SalesRep IS INITIAL
                             THEN sy-uname
                             ELSE visit-SalesRep )
          Status   = COND #( WHEN visit-Status IS INITIAL
                             THEN status-open
                             ELSE visit-Status )
        ) TO updates.
      ENDIF.
    ENDLOOP.

    IF updates IS NOT INITIAL.
      MODIFY ENTITIES OF z_r_visit IN LOCAL MODE
        ENTITY Visit
          UPDATE FIELDS ( SalesRep Status )
          WITH updates
        REPORTED DATA(modify_reported)
        FAILED   DATA(modify_failed).
    ENDIF.

  ENDMETHOD.


**********************************************************************
* Validation: Customer KNA1'de mevcut olmalı
**********************************************************************
  METHOD validateCustomer.

    READ ENTITIES OF z_r_visit IN LOCAL MODE
      ENTITY Visit
        FIELDS ( CustomerID )
        WITH CORRESPONDING #( keys )
      RESULT DATA(visits).

    IF visits IS INITIAL.
      RETURN.
    ENDIF.

    DATA lt_existing TYPE TABLE OF kunnr.

    " FOR ALL ENTRIES — boş kontrolü framework okur (visits zaten dolu)
    SELECT kunnr
      FROM kna1
      FOR ALL ENTRIES IN @visits
      WHERE kunnr = @visits-CustomerID
      INTO TABLE @lt_existing.

    LOOP AT visits INTO DATA(visit).
      APPEND VALUE #( %tky        = visit-%tky
                      %state_area = 'VALIDATE_CUSTOMER' )
             TO reported-visit.

      IF visit-CustomerID IS INITIAL.
        APPEND VALUE #(
          %tky                = visit-%tky
          %state_area         = 'VALIDATE_CUSTOMER'
          %msg                = new_message_with_text(
                                  severity = if_abap_behv_message=>severity-error
                                  text     = |Müşteri ID zorunludur| )
          %element-CustomerID = if_abap_behv=>mk-on
        ) TO reported-visit.
        APPEND VALUE #( %tky = visit-%tky ) TO failed-visit.

      ELSEIF NOT line_exists( lt_existing[ table_line = visit-CustomerID ] ).
        APPEND VALUE #(
          %tky                = visit-%tky
          %state_area         = 'VALIDATE_CUSTOMER'
          %msg                = new_message(
                                  id       = 'Z_SD_VISIT'
                                  number   = '001'
                                  v1       = CONV #( visit-CustomerID )
                                  severity = if_abap_behv_message=>severity-error )
          %element-CustomerID = if_abap_behv=>mk-on
        ) TO reported-visit.
        APPEND VALUE #( %tky = visit-%tky ) TO failed-visit.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


**********************************************************************
* Validation: Ziyaret tarihi bugünden eski olamaz
**********************************************************************
  METHOD validateVisitDate.

    READ ENTITIES OF z_r_visit IN LOCAL MODE
      ENTITY Visit
        FIELDS ( VisitDate )
        WITH CORRESPONDING #( keys )
      RESULT DATA(visits).

    LOOP AT visits INTO DATA(visit).
      APPEND VALUE #( %tky        = visit-%tky
                      %state_area = 'VALIDATE_VISITDATE' )
             TO reported-visit.

      IF visit-VisitDate IS NOT INITIAL AND visit-VisitDate < sy-datum.
        APPEND VALUE #(
          %tky               = visit-%tky
          %state_area        = 'VALIDATE_VISITDATE'
          %msg               = new_message(
                                 id       = 'Z_SD_VISIT'
                                 number   = '002'
                                 severity = if_abap_behv_message=>severity-error )
          %element-VisitDate = if_abap_behv=>mk-on
        ) TO reported-visit.
        APPEND VALUE #( %tky = visit-%tky ) TO failed-visit.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


**********************************************************************
* Validation: Status COMPLETED ise Outcome zorunlu
**********************************************************************
  METHOD validateOutcome.

    READ ENTITIES OF z_r_visit IN LOCAL MODE
      ENTITY Visit
        FIELDS ( Status Outcome )
        WITH CORRESPONDING #( keys )
      RESULT DATA(visits).

    LOOP AT visits INTO DATA(visit).
      APPEND VALUE #( %tky        = visit-%tky
                      %state_area = 'VALIDATE_OUTCOME' )
             TO reported-visit.

      IF visit-Status = status-completed AND visit-Outcome IS INITIAL.
        APPEND VALUE #(
          %tky             = visit-%tky
          %state_area      = 'VALIDATE_OUTCOME'
          %msg             = new_message(
                               id       = 'Z_SD_VISIT'
                               number   = '003'
                               severity = if_abap_behv_message=>severity-error )
          %element-Outcome = if_abap_behv=>mk-on
        ) TO reported-visit.
        APPEND VALUE #( %tky = visit-%tky ) TO failed-visit.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


**********************************************************************
* Action: Complete — Status'u COMPLETED yap
**********************************************************************
  METHOD Complete.

    MODIFY ENTITIES OF z_r_visit IN LOCAL MODE
      ENTITY Visit
        UPDATE FIELDS ( Status )
        WITH VALUE #( FOR k IN keys
                      ( %tky   = k-%tky
                        Status = status-completed ) )
      FAILED   failed
      REPORTED reported.

    READ ENTITIES OF z_r_visit IN LOCAL MODE
      ENTITY Visit
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(visits).

    result = VALUE #(
      FOR v IN visits ( %tky   = v-%tky
                        %param = v ) ).

  ENDMETHOD.


**********************************************************************
* Action: Cancel — Status'u CANCELLED yap
**********************************************************************
  METHOD Cancel.

    MODIFY ENTITIES OF z_r_visit IN LOCAL MODE
      ENTITY Visit
        UPDATE FIELDS ( Status )
        WITH VALUE #( FOR k IN keys
                      ( %tky   = k-%tky
                        Status = status-cancelled ) )
      FAILED   failed
      REPORTED reported.

    READ ENTITIES OF z_r_visit IN LOCAL MODE
      ENTITY Visit
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(visits).

    result = VALUE #(
      FOR v IN visits ( %tky   = v-%tky
                        %param = v ) ).

  ENDMETHOD.

ENDCLASS.
