public with sharing class ClientAccountInfoController {
    //------------------------------------------------------------------------------
    /*              Class Document
1. Create New Class to Find the Account Info from VPO Client
*/
    
    /*              Class History
SP136 - gte Franchsie Client A/R Balance from VPO using Rest Service

*/
    //------------------------------------------------------------------------------
    
    public class ClientAccountInfoControllerException extends Exception {}
    
    public  ID accountId{get; set;}
    public  Account acct{get; set;}
    public Decimal AccountBalance{get; set;}
    public List<InvoiceList> invlst{get; set;}
    
    
    public  Boolean showMessageDialog {get; set;}
    public  String  message {get; set;}
    
    public ClientAccountInfoController(ApexPages.StandardController controller) {
        this.accountId = controller.getRecord().Id ;
        invlst = new List<InvoiceList>();
    }
    /*
public class ClientInfoSum{
public Integer ClientId = 0;
public Decimal TotalBalance = 0.00;
public string ErrorMessage = '';
}
*/
    
    public PageReference initialize () {
        
        AccountBalance = 0.00;
        
        this.acct = getAccount(this.accountId);
        if ( acct == null) {
            this.message = 'Account Not Passed from URL';
            this.showMessageDialog = true;
            return null;
        }
        
        
        
        // Can only work on accounts of type 'Client.' and has External ID 
        if ( acct.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c) {
            this.message = 'Franchise is using SF Billing, please view  \'Unpaid Invoice Balance\' on account page';
            this.showMessageDialog = true;
            return null;        
        }
        if (acct.type != 'Client') {
            this.message = 'This account (' + acct.Name + ') must be a client to display this information';
            this.showMessageDialog = true;
            return null;
        }
        
        if (Util.isBlank(acct.zvp_external_id__c)) {
            this.message = 'Account (' + acct.Name + ') not created in VPO';
            this.showMessageDialog = true;
            return null;
        }
        
        this.getAccountDetailsFromVPO(acct.zvp_external_id__c);     // Call Rest Call 
        
        return null;
    }
    //---------------------------------------------------------------------------------------------//  
    
    public static Account getAccount (id accountId){
        // Read Account Record Fields    
        List<Account> accountList = [
            Select
            a.Id,
            a.Name,
            a.CreatedDate,
            a.BillingStreet,
            a.BillingCity,
            a.BillingState,
            a.BillingCountry,
            a.BillingPostalCode,
            a.Phone,
            a.Type,
            a.ZVP_Franchise__c,
            a.ZVP_Franchise__r.id,
            a.ZVP_Franchise__r.Type,
            a.ZVP_Franchise__r.AccountNumber,
            a.ZVP_NAIC__r.NAIC__c,
            a.ZVP_Valpak_Org_ID__c,
            a.ZVP_External_ID__c,
            a.ZVP_Email__c,
            a.ZVP_VPO_STAFF_ID__c,
            a.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c
            From
            Account a
            Where
            Id = :accountId];
        if (accountList == null || accountList.size () == 0) {
            return null;
        }
        return accountList.get (0);
        
    }    // get Account
    
    public PageReference showMessageDialog () {
        this.showMessageDialog = true;
        
        return null;
    }
    
    public PageReference dismissMessageDialog () {
        this.showMessageDialog = false;
        return new PageReference ('/' + this.accountId);
    }
    
    public PageReference close() {
        return new PageReference ('/' + this.accountId);
    }
    
    //---------------------------------------------------------------------------------------------//   
    public void getAccountDetailsFromVPO( string franclient){
        
        
        
        //list<Integer> lstClntsIn = New List<Integer>();
        // Check if Franchise Client is Not Blank
        if (franclient == '' ) return;
        
        // Add Client 5 Digits to Array of Ints List as Rest Service Body
        //       lstClntsIn.add(integer.valueof( franclient.substring(4,9) ));
        System.debug('Input Client: ' + franclient);
        System.debug('Client Id' + franclient.substring(4,9));
        //       String sbody = JSON.serialize(lstClntsIn); 
        
        Http h = new Http();
        HttpRequest req = new HttpRequest();
        req.setMethod('GET');
        req.setTimeout(10000);
        String valpak_api_url = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Valpak_API_URL__c);
        req.setEndpoint( valpak_api_url + 
                        '/ent/sales/v1/clients/invoicebalances?franchiseId=' + franclient.substring(0,4) +
                        '&clientId=' + franclient.substring(4,9));
        
        
        req.setHeader('Content-Type',  'application/json');
        //       req.setBody(sbody);
        //       System.debug(sbody);
        
        String authorizationKey = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Valpak_API_Key__c);
        req.setHeader('Authorization', 'Bearer ' + authorizationKey);
        
        // Call REST Call with http Request
        try {
            HttpResponse res = h.send(req);
            if (res.getStatus() != 'OK') {
                throw new CustomException();
            }
            Process_json_Data(res);            
        } 
        catch(Exception e) { 
            apexpages.Message msgText = new Apexpages.Message( ApexPages.Severity.Error, 'An error occurred while fetching the client A/R. Please try again or reach out to support center.');
            apexpages.addmessage(msgText); 
            AccountBalance = null;
            return ;
        }
        
        
    }               // get VPO Acct Details
    
    public void Process_json_Data(  HttpResponse res){
        String jsonDataRet;
        
        System.debug('Ret Status:' + res.getStatus() );
        
        jsonDataRet = res.getBody();
        System.debug('Return Json Data' + jsonDataRet);
        /*
Map<String, Object> m = (Map<String, Object>) JSON.deserializeUntyped(jsonDataRet);
List<Object> acctSummaries = (List<Object>) m.get('ClientAccountSummaries');
System.debug('Ret Clnt Sum :' + acctSummaries );

Map<String, Object> ClntInfo = (Map<String, Object>) acctSummaries[0];
System.debug('Ret Clnt Info :' + ClntInfo );

ClientInfoSum clinfo = new ClientInfoSum();
clinfo.ErrorMessage = (String) ClntInfo.get('ErrorMessage');
clinfo.TotalBalance = (Decimal) ClntInfo.get('TotalBalance');
clinfo.ClientId = (Integer) ClntInfo.get('ClientId');
System.debug('Ret Cl Info :' + clinfo );
System.debug('Clinet Total Balance: ' + clinfo.TotalBalance);

if ( ! Util.isBlank(clinfo.ErrorMessage ) ) {
apexpages.Message msgText2 = new Apexpages.Message( ApexPages.Severity.Error,
'Valpak Client Info Error Occured: ' + clinfo.ErrorMessage );
apexpages.addmessage(msgText2);                          
return ;
}       // Error

*/
        AccountBalance = 0;
        List<InvoiceContract> invresults = (List<InvoiceContract>)JSON.deserialize(res.getBody(), List<InvoiceContract>.class);
        for ( InvoiceContract inv: invresults )    { 
            InvoiceList il = new InvoiceList(); 
            il.InvoiceNo = inv.InvoiceNo;
            il.JobDateId = inv.JobDateId;
            system.debug('Date Time:' + inv.DueDate);
            system.debug('Date Str:' + inv.DueDate.substring(0,10)); 
            il.DueDate =  date.valueOf(inv.DueDate.substring(0,10));
            system.debug('Date Val:' + il.DueDate);
            il.InvoiceTotal = inv.InvoiceTotal;
            il.InvoiceBalance = inv.InvoiceBalance;
            il.DueDays = il.DueDate.daysBetween( System.Today());           // Calc Due Days
            if ( il.DueDays <= 0)
                il.DueDays = 0;
            invlst.add(il);  
            
            AccountBalance += il.InvoiceBalance;            // Add to Total Balance 
        }
        System.debug('Clinet AccountBalance: ' + AccountBalance);
        return;
        
    }   // Process Json
    public List<InvoiceList> getInvList() {  
        return invlst ;
    }
    //---------------------------------------------------------------------------------------------//  
    public class InvoiceList{
        public Integer InvoiceNo{get;set;}
        public Integer JobDateId{get;set;}
        public Date DueDate{get;set;}
        public Decimal InvoiceTotal{get;set;}
        public Decimal InvoiceBalance{get;set;}
        public Integer DueDays{get;set;}
    }
    
    public class InvoiceContract{
        public Integer InvoiceNo{get;set;}
        public Integer JobDateId{get;set;}
        public String DueDate{get;set;}
        public Decimal InvoiceTotal{get;set;}
        public Decimal InvoiceBalance{get;set;}
    }
    //---------------------------------------------------------------------------------------------//
    
    public class CustomException extends Exception{}
    
} // End of Main Class