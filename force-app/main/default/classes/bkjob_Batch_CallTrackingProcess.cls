public without sharing class bkjob_Batch_CallTrackingProcess  implements Database.batchable<SOBject>, Database.AllowsCallouts,  Database.Stateful{
    

public Database.QueryLocator Start(Database.BatchableContext bc){
    string accessToken = ConvirzaAPICalls.getAccessToken(); 
    String query =
            'SELECT Id, Name, ZVP_Action_Type__c, ZVP_Related_Id_Type__c ' +
            ' ,ZVP_Related_Record_Id__c, ZVP_Data_Param_1__c ' +
            ' ,Status__c, ZVP_Process_Attempts__c, ZVP_Error_Message__c ' +
            ' FROM ZVP_QO_INTERFACE__c WHERE ZVP_Queue_Type__c = \'Call Tracking\' ' +
            ' and Status__c in (\'NEW\', \'REPROCESS\') ' +
            ' order by Name';
    system.debug('Query: ' + query);
    return Database.getQueryLocator(query); 
}

public void Execute(Database.BatchableContext bc, List<ZVP_QO_INTERFACE__c> outQueues ){
    for ( ZVP_QO_INTERFACE__c oq: outQueues){
        ProcessQueueRecords(oq);
    }
    update outQueues;
    
}

@TestVisible
private void ProcessQueueRecords(ZVP_QO_INTERFACE__c outQueue) {
    List<ZVP_List_Request__c> lstDr = [SELECT Id, Name, ZVP_Account__c, ZVP_Account__r.Name, ZVP_Account__r.ZVP_External_ID__c ,
        ZVP_List_Request_Status__c, ZVP_Call_Tracking_Line_Status__c,
        ZVP_Convirza_Process_Message__c,ZVP_Line_Deletion_Date__c,
        ZVP_Convirza_Campaign_Id__c , ZVP_Call_Tracking_Line__c , ZVP_Forwarding_Number__c ,
        ZVP_Preferred_Area_Code__c , ZVP_Convirza_Flow_Id__c , ZVP_Convirza_CT_Line_Id__c ,
        ZVP_Line_Provision_Date__c, ZVP_Line_Activation_Date__c, ZVP_Line_Deactivation_Date__c,
        ZVP_Subject__c,  ZVP_Record_Call__c 
    FROM ZVP_List_Request__c 
    WHERE Id = :outQueue.ZVP_Related_Record_Id__c];
    
    if (lstDr == null || lstDr.size() == 0){
            outQueue.Status__c = 'ERROR';
            outQueue.ZVP_Error_Message__c = 'No List Request found';
            outQueue.ZVP_Process_Attempts__c++;
            return;
    }
    ZVP_List_Request__c dr = lstDr[0];
    Account acct = [select id, Name, ZVP_Convirza_Group_Id__c from Account where id = :dr.ZVP_Account__c];

    String ctGrpName = dr.ZVP_Account__r.Name + ' (' + dr.ZVP_Account__r.ZVP_External_ID__c +')';

    switch on outQueue.ZVP_Action_Type__c {
        when 'Group' {
            String grpExtId = dr.ZVP_Account__r.ZVP_External_ID__c;
            if (grpExtId == null ){
                grpExtId = dr.ZVP_Account__c;       // For Prospects Use SF 18 Digit Id
            }
            String grpRes = ConvirzaAPICalls.upsertGroup((Integer) acct.ZVP_Convirza_Group_Id__c,
                    //dr.ZVP_Account__r.ZVP_External_ID__c, 
                    grpExtId,
                    ctGrpName);
            system.debug('grpRes:' + grpRes);
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(grpRes);
            system.debug('responseMap:' + responseMap);
            List<Object> dataList = (List<Object>) responseMap.get('data');
            for (Object dataObj : dataList) {
                Map<String, Object> dataItem = (Map<String, Object>) dataObj;
                //system.debug('result:' + (String) dataItem.get('result'));
                //system.debug('data:' + (String) dataItem.get('data'));
                if ( (String) dataItem.get('result') == 'error'){
                    outQueue.Status__c = 'ERROR';
                    outQueue.ZVP_Error_Message__c = (String) dataItem.get('err');
                    outQueue.ZVP_Process_Attempts__c++;
                    dr.ZVP_Convirza_Process_Message__c = 'Group Upsert Failed : ' + outQueue.ZVP_Error_Message__c ;
                    
                }
                if ( (String) dataItem.get('result') == 'success'){
                    Integer newGrpId = (Integer) dataItem.get('data');
                    system.debug('New Group Id:' + newGrpId);
                    outQueue.Status__c = 'SUCCESS';
                    outQueue.ZVP_Error_Message__c = 'Group Upserted: ' + newGrpId;
                    outQueue.ZVP_Process_Attempts__c++;
                    outQueue.ZVP_Sent_Timestamp__c = system.now();

                    dr.ZVP_Convirza_Process_Message__c = 'Group Upserted: ' + newGrpId;
                    // Up on New Group Sucess Update the Client Account with New Group Id
                    if ( acct.ZVP_Convirza_Group_Id__c <> newGrpId){
                        acct.ZVP_Convirza_Group_Id__c = newGrpId;
                        update acct;
                    }
                    
                }
            }
            update dr;  // Update Status Back to DR
        }
        when 'Campaign' {
            DateTime st_dt;
            if ( dr.ZVP_Line_Activation_Date__c == null)
                dr.ZVP_Line_Activation_Date__c = system.Today(); // Activate Tdoay
           
            st_dt = Datetime.newInstanceGMT(dr.ZVP_Line_Activation_Date__c.year(), dr.ZVP_Line_Activation_Date__c.month(), dr.ZVP_Line_Activation_Date__c.day(),5,0,0);
            
            if ( st_dt <= system.Now()) st_dt = system.now().addMinutes(10);    // 10 min Adter Current Time 
            
            Datetime end_dt = null;

            if ( dr.ZVP_Subject__c == null) dr.ZVP_Subject__c = acct.Name;
            if ( dr.ZVP_Line_Deactivation_Date__c <> null)
                    end_dt = Datetime.newInstanceGMT(dr.ZVP_Line_Deactivation_Date__c.year(), dr.ZVP_Line_Deactivation_Date__c.month(), dr.ZVP_Line_Deactivation_Date__c.day(),23,0,0);
            if ( end_dt <= system.Now()) end_dt = system.now().addMinutes(10);
              
            String camp_name = '(' + dr.Name + ')' + dr.ZVP_Subject__c ;
            camp_name = camp_name.left(125);
            String campRes = ConvirzaAPICalls.UpsertCampaign( (Integer) dr.ZVP_Convirza_Campaign_Id__c,
                            camp_name, dr.Name,
                            'active', 
                            st_dt,
                            end_dt,
                            (Integer)  acct.ZVP_Convirza_Group_Id__c,
                            dr.ZVP_Forwarding_Number__c);

            system.debug('campRes:' + campRes);
            List<Object> responseList = (List<Object>) JSON.deserializeUntyped(campRes);
            system.debug('responseList:' + responseList);
            for (Object obj : responseList) {
                // Each element in the list is a Map
                Map<String, Object> jsonData = (Map<String, Object>) obj;

                if ( (String) jsonData.get('result') == 'error'){
                    outQueue.Status__c = 'ERROR';
                    outQueue.ZVP_Error_Message__c = (String) jsonData.get('data');
                    outQueue.ZVP_Process_Attempts__c++;
                    if ( outQueue.ZVP_Error_Message__c.contains('Please contact customer service')){
                        dr.ZVP_Convirza_Process_Message__c = 'Campaign Upsert Failed : ' + 'Something went wrong. Please open a Call Tracking Support Case.';
                    }
                    else {
                        dr.ZVP_Convirza_Process_Message__c = 'Campaign Upsert Failed : ' + outQueue.ZVP_Error_Message__c ;
                    }
                    
                    
                }
                if ( (String) jsonData.get('result') == 'success'){
                    Integer newCampId = (Integer) jsonData.get('data');
                    system.debug('New Campaign Id:' + newCampId);
                    outQueue.Status__c = 'SUCCESS';
                    outQueue.ZVP_Error_Message__c = 'Campaign Upserted: ' + newCampId;
                    outQueue.ZVP_Process_Attempts__c++;
                    outQueue.ZVP_Sent_Timestamp__c = system.now();

                    dr.ZVP_Convirza_Process_Message__c = 'Campaign Upserted: ' + newCampId;
                    // Up on New Campaign Sucess Update the DR with New Campaign Id
                    dr.ZVP_Convirza_Campaign_Id__c = newCampId;
                    //dr.ZVP_List_Request_Status__c = 'Completed';
                    
                }
            }
            update dr;  // Update Status Back to DR

        }
        when 'CT Num' {
            string ctLine = dr.ZVP_Call_Tracking_Line__c;
            Integer ctLineId = (Integer) dr.ZVP_Convirza_CT_Line_Id__c;

            if ( dr.ZVP_Line_Activation_Date__c == null) dr.ZVP_Line_Activation_Date__c = system.Today().addDays(1); // Activate Tommrrow
                // Search for CT Line

            if ( ctLine == null || ctLineId == null || ctLineId == 0){
            String ctLineRes = ConvirzaAPICalls.getNumbersSearch(dr.ZVP_Preferred_Area_Code__c.format(), ctLine, ctLineId);
            system.debug('ctLineRes:' + ctLineRes);
                
            // Parse the JSON response
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(ctLineRes);

            // Check if the result is success and there's no error
            if (responseMap.get('result') == 'success' && responseMap.get('err') == null) {
                // Extract the data (which is a list of maps)
                List<Object> dataList = (List<Object>) responseMap.get('data');
                
                // Loop through each item in the data list
                for (Object dataObj : dataList) {
                    Map<String, Object> dataItem = (Map<String, Object>) dataObj;
                    
                    // Get the number_id and number from each item
                    String numberIdStr = (String) dataItem.get('number_id');
                    String ctnumber = (String) dataItem.get('number');
                    Integer source = (Integer) dataItem.get('source');
                    if (  Util.cleanupString(numberIdStr) ==  null ) continue;   // Not Valid Number Id 
                    // Output the number_id and number
                    System.debug('Number ID: ' + numberIdStr + ', Number: ' + ctnumber + ', source: ' + source );
                    ctLine = ctnumber;
                    ctLineId = Integer.valueOf(numberIdStr);
                    break;      // First Number Only
                }
                if ( ctLineId == null || ctLineId == 0){
                    outQueue.Status__c = 'ERROR';
                    outQueue.ZVP_Error_Message__c = 'CT Number Search Not Found Valid Numbers for Area Code:' + dr.ZVP_Preferred_Area_Code__c.format() ;
                    outQueue.ZVP_Process_Attempts__c++;
                    dr.ZVP_Convirza_Process_Message__c = outQueue.ZVP_Error_Message__c;
                    update dr;
                    Util.sendMail('salesforcecrm@valpak.com', 'CT Number Search Not Found Valid Numbers for Area Code:' + dr.ZVP_Preferred_Area_Code__c.format(), 
                            JSON.serializePretty(dataList));
                    return;
                }   // No Good Number
            }
            if (responseMap.get('result') == 'error' ){
                outQueue.Status__c = 'ERROR';
                outQueue.ZVP_Error_Message__c = (String) responseMap.get('err');
                outQueue.ZVP_Process_Attempts__c++;
                if ( outQueue.ZVP_Error_Message__c.contains('Please contact customer service')){
                        dr.ZVP_Convirza_Process_Message__c = 'Campaign Upsert Failed : ' + 'Something went wrong. Please open a Call Tracking Support Case.';
                    }
                else {
                        dr.ZVP_Convirza_Process_Message__c = 'Campaign Upsert Failed : ' + outQueue.ZVP_Error_Message__c ;
                    }

                 
                
                update dr;
                return;
            }
            }       // CT Line Check

           
            DateTime st_dt = Datetime.newInstanceGMT(dr.ZVP_Line_Activation_Date__c.year(), dr.ZVP_Line_Activation_Date__c.month(), dr.ZVP_Line_Activation_Date__c.day(),5,0,0);
            Datetime end_dt = null;
            if ( dr.ZVP_Line_Deactivation_Date__c <> null)
                    end_dt = Datetime.newInstanceGMT(dr.ZVP_Line_Deactivation_Date__c.year(), dr.ZVP_Line_Deactivation_Date__c.month(), dr.ZVP_Line_Deactivation_Date__c.day(),23,0,0);
 

            String ctRes = ConvirzaAPICalls.upsertCallFlow((Integer) dr.ZVP_Convirza_Flow_Id__c, 
                                dr.Name,
                                ctLineId, ctLine,
                                dr.ZVP_Forwarding_Number__c,
                                (Integer) acct.ZVP_Convirza_Group_Id__c,
                                (Integer) dr.ZVP_Convirza_Campaign_Id__c ,
                                dr.ZVP_Record_Call__c, 
                                st_dt,
                                end_dt ) ;

            system.debug('ctRes:' + ctRes);
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(ctRes);
            system.debug('responseMap:' + responseMap);
            //List<Object> errors = (List<Object>) responseMap.get('errors');
            //if ( errors != null) {
            if ( (String) responseMap.get('result') == 'error'){
                    outQueue.Status__c = 'ERROR';
                    outQueue.ZVP_Error_Message__c = (String) responseMap.get('err');
                    outQueue.ZVP_Process_Attempts__c++;
                    dr.ZVP_Convirza_Process_Message__c = 'CT Upsert Failed : ' + outQueue.ZVP_Error_Message__c ;

            //for (Object errorObj : errors ) {
            /*
                Map<String, Object> errorItem = (Map<String, Object>) errorObj;
                List<Object> details = (List<Object>) errorItem.get('errors');
                for (Object detailObj : details) {
                    Map<String, Object> detail = (Map<String, Object>) detailObj;
                    outQueue.Status__c = 'ERROR';
                    outQueue.ZVP_Error_Message__c = (String) detail.get('message');
                    outQueue.ZVP_Process_Attempts__c++;
                    dr.ZVP_Convirza_Process_Message__c = 'CT Upsert Failed : ' + outQueue.ZVP_Error_Message__c ;
                }
                    */
            //}   // errors
            }
            else {
            List<Object> dataList = (List<Object>) responseMap.get('data');
            for (Object dataObj : dataList) {
                Map<String, Object> dataItem = (Map<String, Object>) dataObj;
                //system.debug('result:' + (String) dataItem.get('result'));
                //system.debug('data:' + (String) dataItem.get('data'));
                if ( (String) dataItem.get('result') == 'error'){
                    outQueue.Status__c = 'ERROR';
                    outQueue.ZVP_Error_Message__c = (String) dataItem.get('err');
                    outQueue.ZVP_Process_Attempts__c++;
                    dr.ZVP_Convirza_Process_Message__c = 'CT Upsert Failed : ' + outQueue.ZVP_Error_Message__c ;
                    
                }
                if ( (String) dataItem.get('result') == 'success'){
                    Integer newCTFLowId = (Integer) dataItem.get('data');
                    if ( dr.ZVP_Convirza_Flow_Id__c != null) newCTFLowId = (Integer) dr.ZVP_Convirza_Flow_Id__c;
                    system.debug('New CT Flow Id:' + newCTFLowId);
                    outQueue.Status__c = 'SUCCESS';
                    outQueue.ZVP_Error_Message__c = 'CT Upserted: ' + newCTFLowId;
                    outQueue.ZVP_Process_Attempts__c++;
                    outQueue.ZVP_Sent_Timestamp__c = system.now();

                    dr.ZVP_Convirza_Process_Message__c = 'CT Upserted: ' + ctLine;
                    // Up on New Call Flow Sucess Update the DR with All Id Values and CT Num
                    if ( dr.ZVP_Convirza_Flow_Id__c == null){
                        dr.ZVP_Convirza_Flow_Id__c = newCTFLowId;
                        dr.ZVP_Call_Tracking_Line__c = ctLine;
                        dr.ZVP_Convirza_CT_Line_Id__c = ctLineId;
                        dr.ZVP_Line_Provision_Date__c = system.today();
                        dr.ZVP_List_Request_Status__c = 'Completed';
                    }
                }
            }
            }
            update dr;  // Update Status Back to DR

        }
        when 'CT Delete' {
            
            String ctDelRes = ConvirzaAPICalls.deleteCallFlow((Integer) dr.ZVP_Convirza_Flow_Id__c); 

            system.debug('ctDelRes:' + ctDelRes);
             // Parse the JSON response
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(ctDelRes);

             // Check if the result is success and there's no error
            if (responseMap.get('result') == 'success' && responseMap.get('err') == null) {
                    outQueue.Status__c = 'SUCCESS';
                    outQueue.ZVP_Error_Message__c = 'CT Deleted: ' + dr.ZVP_Convirza_Flow_Id__c;
                    outQueue.ZVP_Process_Attempts__c++;
                    outQueue.ZVP_Sent_Timestamp__c = system.now();

                    //dr.ZVP_Line_Deletion_Date__c = system.today();
                    dr.ZVP_Convirza_Process_Message__c = 'Delete CT Success: ' + dr.ZVP_Convirza_Flow_Id__c;

                }
            if (responseMap.get('result') == 'error' ){
                    outQueue.Status__c = 'ERROR';
                    outQueue.ZVP_Error_Message__c = (String) responseMap.get('err');
                    outQueue.ZVP_Process_Attempts__c++;
                    dr.ZVP_Convirza_Process_Message__c = 'Delete CT Failed : ' + dr.ZVP_Convirza_Flow_Id__c ;

                }
            update dr;  // Update Status Back to DR

        }
        when else {
            
        }
    }



}

public void Finish(Database.BatchableContext bc) {



}

//Database.executeBatch(new bkjob_Batch_CallTrackingProcess(), 1);

}