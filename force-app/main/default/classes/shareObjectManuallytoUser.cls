global without sharing class shareObjectManuallytoUser {
    @InvocableMethod(label='Share Object Manually to User')
    global static void shareObjectManuallytoUsers(List<objectShareRequest> requests) {
        List<sObject> lstShareRecords = new List<sObject>();
        for (objectShareRequest request : requests) {
            lstShareRecords.add(assignUserShare(request));
        }
        if ( lstShareRecords.size() > 0)
            insert lstShareRecords;
    }

    public static sObject assignUserShare(objectShareRequest request) {
        sObject recShare = Schema.getGlobalDescribe().get(request.shareObjectName.toLowerCase()).newSObject(); 
        recShare.put(request.parentIdFieldName,request.recordId) ;
        recShare.put('UserOrGroupId',request.userId) ; 
        recShare.put(request.accesslevelFieldName,request.accesslevel) ;  
        recShare.put('RowCause','Manual');  
        return recShare;

    }

    global class objectShareRequest {
        @InvocableVariable(required=true)
            global String shareObjectName;
        @InvocableVariable(required=true)
            global ID recordId;
        @InvocableVariable(required=true)
            global ID userId;

        @InvocableVariable(required=true)
            global String accesslevel;
        @InvocableVariable(required=true)
            global String parentIdFieldName;
        @InvocableVariable(required=true)
            global String accesslevelFieldName;
    }

}