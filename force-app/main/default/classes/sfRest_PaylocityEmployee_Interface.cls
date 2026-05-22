@RestResource(urlMapping='/SAP/PaylocityEmployeeUserData')
global with sharing class sfRest_PaylocityEmployee_Interface {

    @HttpPost
    global static List<SAPUserPayload> receiveUserData(List<SAPUserPayload> sapUsers) {
        List<String> updateErrors = new List<String>();
        List<User> usersToUpdate = new List<User>();
       system.debug('Incoming Data for SAP Employee Data:'+sapUsers);
        // Matching keys
        Set<String> emailKeys = new Set<String>();
        Set<String> pernrLast4Set = new Set<String>();
        Set<String> fullNames = new Set<String>();
        Set<String> rptEmailKeys = new Set<String>();
        Set<String> rptPernrLast4Set = new Set<String>();

        for (SAPUserPayload sap : sapUsers) {
            if (String.isNotBlank(sap.WORK_EMAIL)) emailKeys.add(sap.WORK_EMAIL.toLowerCase());
            //if (sap.PERNR != null) pernrLast4Set.add(String.valueOf(sap.PERNR).right(4)); 7/18 interface spec updated
            if (sap.PERNR != null) pernrLast4Set.add(String.valueOf(sap.PERNR));
            fullNames.add((sap.VORNA + ' ' + sap.NACHN).toLowerCase());

            if (String.isNotBlank(sap.RPT_TO_EMAIL)) rptEmailKeys.add(sap.RPT_TO_EMAIL.toLowerCase());
            //if (sap.RPT_TO_PERNR != null) rptPernrLast4Set.add(String.valueOf(sap.RPT_TO_PERNR).right(4));
            if (sap.RPT_TO_PERNR != null) rptPernrLast4Set.add(String.valueOf(sap.RPT_TO_PERNR));
        }

        // Query Users
        Map<String, User> emailUserMap = new Map<String, User>();
        Map<String, User> pernrUserMap = new Map<String, User>();
        Map<String, User> fullNameUserMap = new Map<String, User>();
        Map<String, User> rptEmailUserMap = new Map<String, User>();
        Map<String, User> rptPernrUserMap = new Map<String, User>();

        for (User u : [
            SELECT Id, Email, ZVP_HR_Employee_ID__c, ZVP_Full_Name__c, ZVP_Reports_to__c, ZVP_Position_ID__c, ZVP_Position_Title__c,ManagerId
            FROM User
            WHERE IsActive = true
        ]) {
            if (u.Email != null) emailUserMap.put(u.Email.toLowerCase(), u);
            if (u.ZVP_HR_Employee_ID__c != null) pernrUserMap.put(u.ZVP_HR_Employee_ID__c, u);
            if (u.ZVP_Full_Name__c != null) fullNameUserMap.put(u.ZVP_Full_Name__c.toLowerCase(), u);
            if (u.Email != null) rptEmailUserMap.put(u.Email.toLowerCase(), u);
            if (u.ZVP_HR_Employee_ID__c != null) rptPernrUserMap.put(u.ZVP_HR_Employee_ID__c, u);
        }

        for (SAPUserPayload sap : sapUsers) {
            String emailKey = sap.WORK_EMAIL != null ? sap.WORK_EMAIL.toLowerCase() : null;
            //String pernrLast4 = sap.PERNR != null ? String.valueOf(sap.PERNR).right(4) : null;
            String pernrLast4 = sap.PERNR != null ? String.valueOf(sap.PERNR) : null;
            String fullNameKey = (sap.VORNA + ' ' + sap.NACHN).toLowerCase();

            User matchedUser;
            if (emailKey != null && emailUserMap.containsKey(emailKey)) {
                matchedUser = emailUserMap.get(emailKey);
            } else if (pernrLast4 != null && pernrUserMap.containsKey(pernrLast4)) {
                matchedUser = pernrUserMap.get(pernrLast4);
            } else if (fullNameUserMap.containsKey(fullNameKey)) {
                matchedUser = fullNameUserMap.get(fullNameKey);
            } else {
                continue;
            }

            Boolean needsUpdate = false;
            String sapPernrStr = String.valueOf(sap.PERNR);

            if (matchedUser.ZVP_HR_Employee_ID__c != sapPernrStr) {
                matchedUser.ZVP_HR_Employee_ID__c = sapPernrStr;
                needsUpdate = true;
            }
           /*if (sap.TITLE != null && matchedUser.ZVP_Position_Id__c != sap.TITLE) {
                matchedUser.ZVP_Position_Id__c = sap.TITLE;
                needsUpdate = true;
            }*/
            
            if (sap.TITLE != null && sap.TITLE.isNumeric()) {
                Decimal titleAsNumber = Decimal.valueOf(sap.TITLE);
                if (matchedUser.ZVP_Position_Id__c != titleAsNumber) {
                    matchedUser.ZVP_Position_Id__c = titleAsNumber;
                    needsUpdate = true;
                }
            }
           /* if (sap.TITLE_DESC != null && matchedUser.ZVP_Position_Title__c != sap.TITLE_DESC) {
                matchedUser.ZVP_Position_Title__c = sap.TITLE_DESC;
                needsUpdate = true;
            }*/
            //String currentVal = Util.cleanupString(matchedUser.ZVP_Position_Title__c);
           // String incomingVal = Util.cleanupString(sap.TITLE_DESC);
            
            String currentVal = matchedUser.ZVP_Position_Title__c != null ? matchedUser.ZVP_Position_Title__c.trim() : '';
            String incomingVal = sap.TITLE_DESC != null ? sap.TITLE_DESC.trim() : '';
            
            if (currentVal != incomingVal) {
                matchedUser.ZVP_Position_Title__c = incomingVal;
                needsUpdate = true;
            }
           Id newManagerId;
            
            if (String.isNotBlank(sap.RPT_TO_EMAIL)) {
                User manager = rptEmailUserMap.get(sap.RPT_TO_EMAIL.toLowerCase());
                if (manager != null) {
                    newManagerId = manager.Id;
                }
            }
            
            // PERNR only if email lookup failed
            if (newManagerId == null && sap.RPT_TO_PERNR != null) {
                //String rptLast4 = String.valueOf(sap.RPT_TO_PERNR).right(4);
                String rptLast4 = String.valueOf(sap.RPT_TO_PERNR);
                User manager = rptPernrUserMap.get(rptLast4);
                if (manager != null) {
                    newManagerId = manager.Id;
                }
            }

            if (newManagerId != null && matchedUser.ZVP_Reports_to__c != newManagerId) {
                matchedUser.ZVP_Reports_to__c = newManagerId;
                matchedUser.ManagerId = newManagerId; //330.32. Manager/Reports To Fields
                needsUpdate = true;
            }

            if (needsUpdate) {
                usersToUpdate.add(matchedUser);
            }
        }

        if (!usersToUpdate.isEmpty()) {
            Database.SaveResult[] results = Database.update(usersToUpdate, false);
            for (Integer i = 0; i < results.size(); i++) {
                if (!results[i].isSuccess()) {
                    updateErrors.add('Failed to update User Id: ' + usersToUpdate[i].Id + ' — ' + results[i].getErrors()[0].getMessage());
                }
            }
        }

        // Optional: throw error if needed
        if (!updateErrors.isEmpty()) {
            //throw new AuraHandledException('Partial update failure: ' + String.join(updateErrors, '; '));
           // System.debug( 'Update Errors: ' + updateErrors);
            String subject = 'Paylocity Employee Intf Error ';
            String body = String.join(updateErrors, '; ');
           Util.sendMail('salesforcecrm@valpak.com', subject, body);
           
        }

        return sapUsers; // Return original payload if all goes well
    }

    global class SAPUserPayload {
        public String MANDT;
        public Integer PERNR;
        public String BUKRS;
        public String NACHN;
        public String VORNA;
        public Date HIRE_DATE;
        public Date REHIRE_DATE;
        public Date TERM_DATE;
        public String POSITION_STATUS;
        public String TITLE;
        public String TITLE_DESC;
        public String DEPARTMENT_DESC;
        public String JOB_FUNCTION_DESC;
        public String NAICS_WC_CODE;
        public String NAICS_WC_DESC;
        public String WORK_EMAIL;
        public String REPORTS_TO;
        public Integer RPT_TO_PERNR;
        public String RPT_TO_EMAIL;
        public Date LAST_CHANGE_DATE;
        public Time LAST_CHANGE_TIME;
        public String LAST_CHANGE_BY;
    }
}