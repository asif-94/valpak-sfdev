public with sharing class ZVP_ORGVIEW_Controller {
//------------------------------------------------------------------------------
/*                          Class Document
1. VF Page to View Account for a an Org, if found 
*/

/*                          Class History
SP119 - VF Page to View Account for a an Org, if found
*/

//------------------------------------------------------------------------------

    public String varOrgId_str { get; set; }
    public Integer varOrgId { get; set; }
    public Account org_Account { get; set; }
    
    public ZVP_ORGVIEW_Controller() {
    
    varOrgId_str = ApexPages.currentPage().getParameters().get('OrgId');
    varOrgId  = Integer.valueof(varOrgId_str);
    for ( Account a: [select id, Name from Account where ZVP_Valpak_Org_ID__c = :varOrgId ] ) {
        org_Account = a;
    }
 
    
    } // Constructor
    
public pagereference callpageredirect( ){
    if ( org_Account == null ) return null;
    PageReference pageRef = new PageReference('/' + org_Account.id );
            return pageRef;

}
    
}