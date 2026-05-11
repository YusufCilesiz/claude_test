@AbapCatalog.sqlViewName: 'ZRVISIT'
@AbapCatalog.compiler.compareFilter: true
@AbapCatalog.preserveKey: true
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Visit - Root (Basic) View'

@ObjectModel.semanticKey: ['VisitID']
@VDM.viewType: #BASIC

define root view entity Z_R_Visit
  as select from zsd_visit
  composition [0..*] of Z_R_VisitNote as _Note
{
  key visit_id              as VisitID,
      customer_id           as CustomerID,
      visit_date            as VisitDate,
      visit_type            as VisitType,
      status                as Status,
      subject               as Subject,
      outcome               as Outcome,
      sales_rep             as SalesRep,

      @Semantics.user.createdBy: true
      created_by            as CreatedBy,
      @Semantics.systemDateTime.createdAt: true
      created_at            as CreatedAt,
      @Semantics.user.lastChangedBy: true
      last_changed_by       as LastChangedBy,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed_at       as LastChangedAt,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed_at as LocalLastChangedAt,

      _Note
}
