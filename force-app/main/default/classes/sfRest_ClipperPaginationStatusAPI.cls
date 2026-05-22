@RestResource(urlMapping='/ClipperPaginationStatus/*')
global with sharing class sfRest_ClipperPaginationStatusAPI {
// SF->Pagination APplciation to get All Pages of a Single Issue and Flag Job/NTA Pagination Prcess Started

    @HttpPost
    global static String setBookPaginationStatus(String issueCode, String newStatus){

       String RetStatus = '';

        List<ZVP_JobNTA__c> lstjn = [select id, Name, ZVP_Legacy_Issue__c , ZVP_Job__r.Name, ZVP_Job__r.ZVP_MailDate__c ,
                                            ZVP_Clipper_Book_Pagination_Status__c
                                        from ZVP_JobNTA__c 
                                        where ZVP_Legacy_Issue__c != null
                                        and ZVP_Delete_Flag__c = false
                                        and ZVP_Legacy_Issue__c =: issueCode];
        
        ZVP_JobNTA__c jn;
        if(lstjn.size() == 0){
            RetStatus = 'No Job NTA found for the Issue : ' + issueCode;
            return RetStatus;     // null
        }
        jn = lstjn[0];
       
        // Assign New Status and Update
        jn.ZVP_Clipper_Book_Pagination_Status__c = newStatus;
        try {
            update jn;
            RetStatus = 'Successfully Updated Status:' + jn.ZVP_Legacy_Issue__c + ' to ' + newStatus;
        } catch (Exception e) {
            RetStatus = 'Failed to Updated Status:' + e.getMessage();
        }
        
        return RetStatus;

    }

}