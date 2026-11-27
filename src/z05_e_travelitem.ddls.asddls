@AbapCatalog.extensibility: { extensible: true , allowNewDatasources: false, dataSources: [ 'Item' ], elementSuffix: 'Z05'}
define view entity Z05_E_TravelItem 
    as select from z05_tritem as Item
{ 
  key item_uuid as ItemUuid
}
