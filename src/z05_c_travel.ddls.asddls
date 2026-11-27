@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'Projection Travel 05'
@Metadata.ignorePropagatedAnnotations: true
@Metadata.allowExtensions: true
@Search.searchable: true
define root view entity Z05_C_Travel
  provider contract transactional_query as projection on Z05_R_Travel
{
    @Consumption.valueHelpDefinition: [{ entity: { name: '/DMO/I_Agency_StdVH' , 
                                                   element: 'AgencyID'
                                                 }, label: 'erste Suchhilfe'
                                                                                        
                                       },                                                 
                                        { entity: { name: '/DMO/I_Agency_StdVH' , 
                                                   element: 'AgencyID'                                                   
                                                 },label: 'zweite Suchhilfe',
                                                 qualifier: '--> andere Suchhilfe'
                                        } 
                                      ]                                                                                                                                                                                                                                
    key AgencyId,
    @Search.defaultSearchElement: true         
    key TravelId,
    @Search.defaultSearchElement: true
    Description,
    
    @Consumption.valueHelpDefinition: [{ entity: { name: '/DMO/I_Customer_StdVH' , 
                                                   element: 'CustomerID'
                                                 }                                       }
                                      ]    
    CustomerId,
    BeginDate,
    EndDate,
    @EndUserText.label: 'Duartion (days)'
    Duration,    
    Status,
    CreateAt,
    CreateBy,
    ChangedAt,
    ChangedBy,
    LocChangedAt,
    _TravelItem : redirected to composition child Z05_C_Travelitem    
}
