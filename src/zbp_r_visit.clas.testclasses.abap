**********************************************************************
* ABAP Unit Test — Z_R_Visit behavior pool
*
* CDS test double framework kullanılarak validation ve determination
* mantığı izole şekilde test edilir. Gerçek DB'ye yazılmaz.
**********************************************************************

CLASS ltcl_visit_test DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CLASS-DATA:
      cds_test_env TYPE REF TO if_cds_test_environment,
      sql_test_env TYPE REF TO if_osql_test_environment.

    CLASS-METHODS:
      class_setup,
      class_teardown.

    METHODS:
      setup,
      teardown,

      " Determination
      determination_sets_owner_and_status FOR TESTING RAISING cx_static_check,

      " Validations
      validate_customer_initial_fails FOR TESTING RAISING cx_static_check,
      validate_customer_unknown_fails FOR TESTING RAISING cx_static_check,
      validate_visit_date_past_fails  FOR TESTING RAISING cx_static_check,
      validate_outcome_required       FOR TESTING RAISING cx_static_check,

      " Helpers
      insert_test_customer
        IMPORTING iv_kunnr TYPE kunnr,

      eml_create_visit
        IMPORTING
          iv_customer  TYPE kunnr     DEFAULT '0000010001'
          iv_date      TYPE dats      DEFAULT sy-datum
          iv_type      TYPE c         DEFAULT 'PLANNED'
          iv_subject   TYPE string    DEFAULT `Test ziyareti`
        RETURNING VALUE(rv_visit_id) TYPE sysuuid_x16
        RAISING   cx_static_check.

ENDCLASS.


CLASS ltcl_visit_test IMPLEMENTATION.

  METHOD class_setup.
    " CDS test environment Z_R_Visit ve bağımlılıkları için
    cds_test_env = cl_cds_test_environment=>create(
      i_for_entity = 'Z_R_VISIT' ).

    sql_test_env = cl_osql_test_environment=>create(
      i_dependency_list = VALUE #(
        ( name = 'KNA1' type = 'TABLE' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    cds_test_env->destroy( ).
    sql_test_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    cds_test_env->clear_doubles( ).
    sql_test_env->clear_doubles( ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.
  ENDMETHOD.


  METHOD insert_test_customer.
    DATA lt_kna1 TYPE TABLE OF kna1.
    APPEND VALUE #( kunnr = iv_kunnr ) TO lt_kna1.
    sql_test_env->insert_test_data( lt_kna1 ).
  ENDMETHOD.


  METHOD eml_create_visit.
    DATA(lv_uuid) = cl_system_uuid=>create_uuid_x16_static( ).

    MODIFY ENTITIES OF z_r_visit
      ENTITY Visit
        CREATE FIELDS ( VisitID CustomerID VisitDate VisitType Subject )
          WITH VALUE #( ( %cid       = 'cid1'
                          VisitID    = lv_uuid
                          CustomerID = iv_customer
                          VisitDate  = iv_date
                          VisitType  = iv_type
                          Subject    = iv_subject ) )
      FAILED   DATA(failed)
      REPORTED DATA(reported)
      MAPPED   DATA(mapped).

    rv_visit_id = lv_uuid.
  ENDMETHOD.


**********************************************************************
  METHOD determination_sets_owner_and_status.
    insert_test_customer( '0000010001' ).
    DATA(lv_id) = eml_create_visit( ).

    READ ENTITIES OF z_r_visit
      ENTITY Visit
        FIELDS ( SalesRep Status )
        WITH VALUE #( ( VisitID = lv_id ) )
      RESULT DATA(lt_result).

    cl_abap_unit_assert=>assert_not_initial(
      act = lt_result
      msg = 'Visit oluşturuldu ama okunamadı' ).

    cl_abap_unit_assert=>assert_equals(
      exp = sy-uname
      act = lt_result[ 1 ]-SalesRep
      msg = 'SalesRep otomatik olarak sy-uname olmalı' ).

    cl_abap_unit_assert=>assert_equals(
      exp = 'OPEN'
      act = lt_result[ 1 ]-Status
      msg = 'Status varsayılan OPEN olmalı' ).
  ENDMETHOD.


**********************************************************************
  METHOD validate_customer_initial_fails.
    " CustomerID boş gönder → save'de fail beklenir
    DATA(lv_uuid) = cl_system_uuid=>create_uuid_x16_static( ).

    MODIFY ENTITIES OF z_r_visit
      ENTITY Visit
        CREATE FIELDS ( VisitID CustomerID VisitDate VisitType Subject )
          WITH VALUE #( ( %cid       = 'cid1'
                          VisitID    = lv_uuid
                          CustomerID = '' " boş
                          VisitDate  = sy-datum
                          VisitType  = 'PLANNED'
                          Subject    = 'Test' ) )
      FAILED   DATA(failed)
      REPORTED DATA(reported).

    COMMIT ENTITIES RESPONSES
      FAILED   DATA(commit_failed)
      REPORTED DATA(commit_reported).

    cl_abap_unit_assert=>assert_not_initial(
      act = commit_failed-visit
      msg = 'Boş CustomerID için save fail dönmeli' ).
  ENDMETHOD.


**********************************************************************
  METHOD validate_customer_unknown_fails.
    " KNA1'de olmayan customer → fail beklenir
    " (Test environment'a customer eklemiyoruz)
    DATA(lv_uuid) = cl_system_uuid=>create_uuid_x16_static( ).

    MODIFY ENTITIES OF z_r_visit
      ENTITY Visit
        CREATE FIELDS ( VisitID CustomerID VisitDate VisitType Subject )
          WITH VALUE #( ( %cid       = 'cid1'
                          VisitID    = lv_uuid
                          CustomerID = '0000099999'
                          VisitDate  = sy-datum
                          VisitType  = 'PLANNED'
                          Subject    = 'Test' ) )
      FAILED   DATA(failed)
      REPORTED DATA(reported).

    COMMIT ENTITIES RESPONSES
      FAILED   DATA(commit_failed).

    cl_abap_unit_assert=>assert_not_initial(
      act = commit_failed-visit
      msg = 'Olmayan customer için save fail dönmeli' ).
  ENDMETHOD.


**********************************************************************
  METHOD validate_visit_date_past_fails.
    insert_test_customer( '0000010001' ).
    DATA(lv_uuid) = cl_system_uuid=>create_uuid_x16_static( ).

    MODIFY ENTITIES OF z_r_visit
      ENTITY Visit
        CREATE FIELDS ( VisitID CustomerID VisitDate VisitType Subject )
          WITH VALUE #( ( %cid       = 'cid1'
                          VisitID    = lv_uuid
                          CustomerID = '0000010001'
                          VisitDate  = sy-datum - 5      " 5 gün önce
                          VisitType  = 'PLANNED'
                          Subject    = 'Geçmiş tarihli' ) )
      FAILED   DATA(failed)
      REPORTED DATA(reported).

    COMMIT ENTITIES RESPONSES
      FAILED   DATA(commit_failed).

    cl_abap_unit_assert=>assert_not_initial(
      act = commit_failed-visit
      msg = 'Geçmiş tarih için save fail dönmeli' ).
  ENDMETHOD.


**********************************************************************
  METHOD validate_outcome_required.
    insert_test_customer( '0000010001' ).
    DATA(lv_id) = eml_create_visit( ).

    COMMIT ENTITIES.

    " Outcome boş bırakarak Status'u COMPLETED yapmaya çalış
    MODIFY ENTITIES OF z_r_visit
      ENTITY Visit
        UPDATE FIELDS ( Status )
          WITH VALUE #( ( VisitID = lv_id
                          Status  = 'COMPLETED' ) )
      FAILED   DATA(failed)
      REPORTED DATA(reported).

    COMMIT ENTITIES RESPONSES
      FAILED   DATA(commit_failed).

    cl_abap_unit_assert=>assert_not_initial(
      act = commit_failed-visit
      msg = 'COMPLETED için outcome boşsa fail dönmeli' ).
  ENDMETHOD.

ENDCLASS.
