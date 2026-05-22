@RestResource(urlMapping='/SaveWrapAvailabilityUpdate/*')
global with sharing class sfRest_SaveWrapAvailabilityUpdate {
    @HttpPost
    global static List<WrapStatus> IntfPost(List<WrapStatus> intfd) {
        Logger.debug('sfRest_SaveWrapAvailabilityUpdate called');

        //return if empty
        if (intfd == null) return intfd;

        LogMessage logMessage = new LogMessage('{0} records passed.', intfd.size());
        Logger.debug(logMessage);

        //get Job NTAs
        List<ZVP_JobNTA__c > updatejobNTAs = new List<ZVP_JobNTA__c >();
        Set<String> ExtjobNTAs = new Set<String>();

        Map<String, ZVP_JobNTA__c> mapJobNTA = new map<String, ZVP_JobNTA__c>();

        for(WrapStatus intf : intfd){
            ExtjobNTAs.add(intf.job + '-' + intf.NTA);
        }

        List<ZVP_JobNTA__c> jobNTAs = [ select Id, Name, ZVP_NTA__c, ZVP_NTA_Desc__c, 
                        ZVP_NTA_Qty__c  , ZVP_Wrap_Available_Status__c
                        from ZVP_JobNTA__c where Name in :ExtjobNTAs];

        for(ZVP_JobNTA__c jn : jobNTAs){
            mapJobNTA.put(jn.Name, jn);
        }

        // Now Update the Job NTAs that Found
        for( WrapStatus ws : intfd){
            ZVP_JobNTA__c jn = null;
            jn = mapJobNTA.get(ws.job + '-' + ws.NTA);
            
            if(jn==null){
                ws.ReturnMessage = 'Job NTA not found';
                ws.LogMessage = 'Job NTA not found';
            } 
            else {
                jn.ZVP_Wrap_Available_Status__c = ws.Status_Indicator;

                updatejobNTAs.add(jn);
                ws.ReturnMessage = 'Success';
            }

        }  

        
        // Update Job NTAs
        if(updatejobNTAs.size()>0){

            Database.SaveResult[] srList = Database.update(updatejobNTAs, false);
            Logger.debug('Save Results', srList);
            /*
            for(Database.SaveResult sr : srList){
                string acctExt = mapIdAccount.get(sr.getId()).ZVP_External_ID__c;
                for(WrapStatus abal : intfd){
                    if(abal.ClientId == acctExt){
                        if(sr.isSuccess()){
                            abal.LogMessage = 'Updated';
                        } else {
                            for(Database.Error err : sr.getErrors()) {
                                abal.ReturnMessage += err.getMessage() + ' ';
                                abal.LogMessage += err.getMessage() + ' ';
                            }
                            
                        }
                    }
                }
            }
            */
        }

        Logger.saveLog();

        //return results
        return intfd;
    }

    // This is Interface Data Structure
    global class WrapStatus {
        global String Wrap_Geo_Profile_Id;
        global Date Eff_Start_Date;
        global String Wrap_Name; 
        global String Franchsie_id; // 4xxx
        global String job;          // 616677
        global String NTA;          // AAK
        global String Status_Indicator;
        global String ReturnMessage;
        global String LogMessage;   
    }
}