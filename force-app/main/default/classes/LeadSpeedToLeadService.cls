public class LeadSpeedToLeadService {
    
    private static final String INSIDE_SALES_PROFILE_NAME{
        get{
            return ZVP_Look_Up_Id__mdt.getInstance('Inside_Sales_Profile_Name').ZVP_Id_Value__c;
        }
    }
    
    //private static final String INSIDE_SALES_PROFILE_NAME = 'Profile - 0001c - SDR and ISR with CPQ Pardot and Engage';
    
    private static final String AI_EMAIL_SUBJECT_PREFIX = 'Email sent via Qualified:';
    
    private static final String TASK_TYPE_CALL  = 'Call';
    private static final String TASK_TYPE_EMAIL = 'Email';
    private static final String INSIDE_SALES_QUEUE_NAME = 'Inside Sales';
    
    public static void helper(List<Task> taskNew, Map<Id, Task> taskOldMap){
        Set<Id> taskIdsToProcess = new Set<Id>();
        
        for (Task t : taskNew) {
            if (t.WhoId == null) {
                continue;
            }
            
            // Lead Id prefix
            if (!String.valueOf(t.WhoId).startsWith('00Q')) {
                continue;
            }
            if (isNowCompleted(t, taskOldMap)) {
                taskIdsToProcess.add(t.Id);
            }
        }
        
        if (!taskIdsToProcess.isEmpty()) {
            System.enqueueJob(new LeadSpeedToLeadQueueable(new List<Id>(taskIdsToProcess)));
        }
    }
    
    
    public static Boolean isNowCompleted(Task t, Map<Id, Task> oldMap) {
        Boolean nowCompleted = isCompletedStatus(t.Status);
        if (!nowCompleted) return false;
        
        if (oldMap == null || !oldMap.containsKey(t.Id)) return true; // insert
        
        Task oldT = oldMap.get(t.Id);
        return !isCompletedStatus(oldT.Status);
    }
    
    
    public static void processCompletedTaskIds(List<Id> taskIds) {
        if (taskIds == null || taskIds.isEmpty()) {
            return;
        }
        
        List<Task> tasks = [
            SELECT Id,
            WhoId,
            Type,
            Subject,
            Status,
            CreatedById,
            CreatedDate,
            LastModifiedDate,
            CompletedDateTime,
            ActivityDate
            FROM Task
            WHERE Id IN :taskIds
        ];
        
        if (tasks.isEmpty()) {
            return;
        }
        
        Set<Id> leadIds = new Set<Id>();
        Set<Id> creatorIds = new Set<Id>();
        
        for (Task t : tasks) {
            if (t.WhoId == null || !String.valueOf(t.WhoId).startsWith('00Q')) {
                continue;
            }
            leadIds.add(t.WhoId);
            if (t.CreatedById != null) {
                creatorIds.add(t.CreatedById);
            }
        }
        
        if (leadIds.isEmpty()) {
            return;
        }
        
        Map<Id, Lead> leads = new Map<Id, Lead>([
            SELECT Id,
            CreatedDate,
            OwnerId,
            ZVP_Franchise__c,
            ZVP_First_AI_Touch_Datetime__c,
            ZVP_First_Inside_Sales_Touch_Datetime__c,
            /*ZVP_First_Field_Touch_Datetime__c,*/
            ZVP_Inside_Sales_Queue_Entry_Datetime__c,
            ZVP_First_Touch_Team__c,
            ZVP_First_Touch_DateTime__c,
            ZVP_Time_To_First_Touch_AI__c,
            ZVP_Time_To_First_Touch_Inside_Sales__c,
            /*ZVP_Time_To_First_Touch_Field_Sales__c,*/
            ZVP_Overall_Time_To_First__c
            FROM Lead
            WHERE Id IN :leadIds WITH SYSTEM_MODE
            FOR UPDATE 
        ]);
        
        for(Lead l: leads.values()){
            System.debug(l.ZVP_Franchise__c);
        }
        
        Map<Id, User> creators = creatorIds.isEmpty()
            ? new Map<Id, User>()
            : new Map<Id, User>([
                SELECT Id, TimeZoneSidKey, Profile.Name
                FROM User
                WHERE Id IN :creatorIds
            ]);
        
        Id insideSalesQueueId = getInsideSalesQueueId();
        if (insideSalesQueueId == null) {
            return;
        }
        
        Map<Id, Lead> leadsToUpdateById = new Map<Id, Lead>();
        Set<Id> fieldTouchLeadIds = new Set<Id>();
        
        for (Task t : tasks) {
            if (t.WhoId == null || !leads.containsKey(t.WhoId)) {
                continue;
            }
            
            Lead ld = leads.get(t.WhoId);
            User u = creators.get(t.CreatedById);
            Datetime touchDt = getTaskCompletionDateTime(t);
            
            // AI First Touch
            if (isAiTouchTask(t) && ld.ZVP_First_AI_Touch_Datetime__c == null) {
                ld.ZVP_First_AI_Touch_Datetime__c = touchDt;
                
                String tzSid = (u != null && !String.isBlank(u.TimeZoneSidKey))
                    ? u.TimeZoneSidKey
                    : UserInfo.getTimeZone().getID();
                
                Long secsLocal = BusinessTimeUtil.businessSeconds(
                    ld.CreatedDate,
                    touchDt,
                    tzSid,
                    BusinessTimeUtil.WindowMode.USER_TIMEZONE_9_TO_7
                );
                
                ld.ZVP_Time_To_First_Touch_AI__c = BusinessTimeUtil.secondsToDHMS(secsLocal);
                
                applyFirstTouchClassification(ld);
                leadsToUpdateById.put(ld.Id, ld);
                continue;
            }
            
            // Inside Sales First Touch
            if (isCallTask(t)
                && ld.OwnerId == insideSalesQueueId
                && ld.ZVP_First_Inside_Sales_Touch_Datetime__c == null
                && isInsideSalesUser(u)) {
                    
                    ld.ZVP_First_Inside_Sales_Touch_Datetime__c = touchDt;
                    
                    String tzSid = (u != null && !String.isBlank(u.TimeZoneSidKey))
                        ? u.TimeZoneSidKey
                        : UserInfo.getTimeZone().getID();
                    
                    Long secsLocal = BusinessTimeUtil.businessSeconds(
                        ld.CreatedDate,
                        touchDt,
                        tzSid,
                        BusinessTimeUtil.WindowMode.USER_TIMEZONE_9_TO_7
                    );
                    
                    ld.ZVP_Time_To_First_Touch_Inside_Sales__c = BusinessTimeUtil.secondsToDHMS(secsLocal);
                    
                    applyFirstTouchClassification(ld);
                    leadsToUpdateById.put(ld.Id, ld);
                    continue;
                }
            
            // Field Sales First Touch
            /*if (isCallTask(t)
                && ld.ZVP_First_Field_Touch_Datetime__c == null
                && isFieldSalesUser(u)
                && ld.OwnerId != null
                && String.valueOf(ld.OwnerId).startsWith('005')) {
                    
                    String tzSid = (u != null && !String.isBlank(u.TimeZoneSidKey))
                        ? u.TimeZoneSidKey
                        : UserInfo.getTimeZone().getID();
                    
                    ld.ZVP_First_Field_Touch_Datetime__c = touchDt;
                    //fieldTouchLeadIds.add(ld.Id);
                    //
                    Long secsLocal = BusinessTimeUtil.businessSeconds(
                        ld.CreatedDate,
                        touchDt,
                        tzSid,
                        BusinessTimeUtil.WindowMode.USER_TIMEZONE_9_TO_7
                    );
                    
                    ld.ZVP_Time_To_First_Touch_Field_Sales__c = BusinessTimeUtil.secondsToDHMS(secsLocal);
                    
                    applyFirstTouchClassification(ld);
                    leadsToUpdateById.put(ld.Id, ld);
                }*/
        }
        
        /*if (!fieldTouchLeadIds.isEmpty()) {
            Map<Id, Datetime> fieldAssignTimes = LeadHistoryUtil.getLatestOwnerAssignmentTime(fieldTouchLeadIds);
            
            for (Id leadId : fieldTouchLeadIds) {
                Lead ld = leadsToUpdateById.get(leadId);
                if (ld == null) {
                    continue;
                }
                
                Datetime startAssign = ld.CreatedDate;//fieldAssignTimes.get(ld.Id);
                Datetime endTouch = ld.ZVP_First_Field_Touch_Datetime__c;
                
                if (startAssign != null && endTouch != null) {
                    Long secsLocal = BusinessTimeUtil.businessSeconds(
                        startAssign,
                        endTouch,
                        UserInfo.getTimeZone().getID(),
                        BusinessTimeUtil.WindowMode.USER_TIMEZONE_9_TO_7
                    );
                    
                    ld.ZVP_Time_To_First_Touch_Field_Sales__c = BusinessTimeUtil.secondsToDHMS(secsLocal);
                }
            }
        }*/
        
        for (Lead ld : leadsToUpdateById.values()) {
            if (ld.ZVP_First_Touch_DateTime__c != null) {
                Long secsLocal = BusinessTimeUtil.businessSeconds(
                    ld.CreatedDate,
                    ld.ZVP_First_Touch_DateTime__c,
                    UserInfo.getTimeZone().getID(),
                    BusinessTimeUtil.WindowMode.USER_TIMEZONE_9_TO_7
                );
                
                ld.ZVP_Overall_Time_To_First__c = BusinessTimeUtil.secondsToDHMS(secsLocal);
            }
        }
        
        if (!leadsToUpdateById.isEmpty()) {
            System.debug(JSON.serializePretty(leadsToUpdateById.values()));
            for(Lead l: leadsToUpdateById.values()){
                System.debug(l.ZVP_Franchise__c);
            }
            update leadsToUpdateById.values();
        }
    }
    
    
    // Lead owner changes
    public static void handleLeadOwnerChanges(List<Lead> newList, Map<Id, Lead> oldMap) {
        if (newList == null || newList.isEmpty() || oldMap == null) {
            return;
        }
        
        Id insideSalesQueueId = getInsideSalesQueueId();
        if (insideSalesQueueId == null) {
            return;
        }
        
        for (Lead neu : newList) {
            Lead old = oldMap.get(neu.Id);
            
            if (old == null) {
                continue;
            }
            
            if (neu.OwnerId != old.OwnerId
                && neu.OwnerId == insideSalesQueueId
                && neu.ZVP_Inside_Sales_Queue_Entry_Datetime__c == null) {
                    
                    neu.ZVP_Inside_Sales_Queue_Entry_Datetime__c = System.now();
                }
        }
    }
    
    
    private static Id getInsideSalesQueueId() {
        List<Group> queues = [
            SELECT Id
            FROM Group
            WHERE Type = 'Queue'
            AND Name = :INSIDE_SALES_QUEUE_NAME
            LIMIT 1
        ];
        
        return queues.isEmpty() ? null : queues[0].Id;
    }
    
    private static Boolean isCompletedStatus(String status) {
        if (String.isBlank(status)) return false;
        
        String s = status.trim().toLowerCase();
        return (s == 'completed' || s == 'completed call' || s == 'complete');
    }
    
    private static Boolean isAiTouchTask(Task t) {
        if (t == null) return false;
        
        Boolean isEmailType = (t.Type == TASK_TYPE_EMAIL);
        Boolean subjectMatch = (t.Subject != null && t.Subject.startsWith(AI_EMAIL_SUBJECT_PREFIX));
        
        return isEmailType && subjectMatch;
    }
    
    private static Boolean isCallTask(Task t) {
        return (t != null && t.Type == TASK_TYPE_CALL);
    }
    
    private static Boolean isInsideSalesUser(User u) {
        return u != null
            && u.Profile != null
            && u.Profile.Id == INSIDE_SALES_PROFILE_NAME;
    }
    
    private static Boolean isFieldSalesUser(User u) {
        return u != null
            && u.Profile != null
            && u.Profile.Id != INSIDE_SALES_PROFILE_NAME;
    }
    
    private static Datetime getTaskCompletionDateTime(Task t) {
        if (t.CompletedDateTime != null) return t.CompletedDateTime;
        
        if (t.ActivityDate != null) {
            return Datetime.newInstance(t.ActivityDate, Time.newInstance(23, 59, 59, 0));
        }
        
        return (t.LastModifiedDate != null) ? t.LastModifiedDate : t.CreatedDate;
    }
    
    private static void applyFirstTouchClassification(Lead ld) {
        Datetime ai  = ld.ZVP_First_AI_Touch_Datetime__c;
        Datetime ins = ld.ZVP_First_Inside_Sales_Touch_Datetime__c;
        Datetime fld = null;//ld.ZVP_First_Field_Touch_Datetime__c;
        
        Datetime earliest = null;
        String team = 'None';
        
        if (ai != null) {
            earliest = ai;
            team = 'AI';
        }
        
        if (ins != null && (earliest == null || ins.getTime() < earliest.getTime())) {
            earliest = ins;
            team = 'Inside Sales (SDR)';
        }
        
        if (fld != null && (earliest == null || fld.getTime() < earliest.getTime())) {
            earliest = fld;
            team = 'Field Sales';
        }
        
        ld.ZVP_First_Touch_DateTime__c = earliest;
        
        if (!Test.isRunningTest()) {
            ld.ZVP_First_Touch_Team__c = (earliest == null) ? 'None' : team;
        }
    }
}

/*public class LeadSpeedToLeadService {
    
    

    private static final String USER_POSITION_FIELD = 'ZVP_Position_Title__c';

    private static final String ROLE_INSIDE_SALES = 'Inside Sales Consultant';
    private static final String ROLE_FIELD_SALES  = 'Media Sales Consultant';

    private static final String AI_EMAIL_SUBJECT_PREFIX = 'Email sent via Qualified:';

    // Task filters
    private static final String TASK_TYPE_CALL  = 'Call';
    private static final String TASK_TYPE_EMAIL = 'Email';

    // ============================================================
    // Public entry: Tasks
    // ============================================================
    public static void handleTasks(List<Task> newList, Map<Id, Task> oldMap) {
        if (newList == null || newList.isEmpty()) return;

        // Only process tasks related to Leads
        Set<Id> leadIds = new Set<Id>();
        Set<Id> creatorIds = new Set<Id>();

        for (Task t : newList) {
            if (t.WhoId == null) continue;
            if (String.valueOf(t.WhoId).startsWith('00Q')) {
                // Only when task is "Completed" now (on insert, or on update from non-completed → completed)
                if (!isNowCompleted(t, oldMap)) continue;

                leadIds.add(t.WhoId);
                if (t.CreatedById != null) creatorIds.add(t.CreatedById);
            }
        }
        if (leadIds.isEmpty()) return;

        Map<Id, Lead> leads = new Map<Id, Lead>([
            SELECT Id, CreatedDate, OwnerId,
                   ZVP_First_AI_Touch_Datetime__c,
                   ZVP_First_Inside_Sales_Touch_Datetime__c,
                   ZVP_First_Field_Touch_Datetime__c,
                   ZVP_Inside_Sales_Queue_Entry_Datetime__c,
                   ZVP_First_Touch_Team__c,
                   ZVP_First_Touch_DateTime__c,
                   ZVP_Time_To_First_Touch_AI__c,
                   ZVP_Time_To_First_Touch_Inside_Sales__c,
                   ZVP_Time_To_First_Touch_Field_Sales__c,
                   ZVP_Overall_Time_To_First__c
                   
            FROM Lead
            WHERE Id IN :leadIds
            FOR UPDATE
        ]);

        // Query creators for role detection
        Map<Id, User> creators = creatorIds.isEmpty()
            ? new Map<Id, User>()
            : new Map<Id, User>([
                SELECT Id, TimeZoneSidKey, ZVP_Position_Title__c
                FROM User
                WHERE Id IN :creatorIds
            ]);

        
        Set<Id> fieldTouchLeadIds = new Set<Id>();

        // Prepare lead updates
        List<Lead> toUpdate = new List<Lead>();
        
        Id INSIDE_SALES_QUEUE_ID = [select id,Name,Type from Group where Type = 'Queue' AND Name = 'Inside Sales' LIMIT 1]?.Id;

        for (Task t : newList) {
            if (t.WhoId == null || !leads.containsKey(t.WhoId)) continue;
            Lead ld = leads.get(t.WhoId);

            // Determine “touch moment” = completion datetime
            Datetime touchDt = getTaskCompletionDateTime(t);

            // AI First Touch (Email task + subject match)
            if (isAiTouchTask(t) && ld.ZVP_First_AI_Touch_Datetime__c == null) {
                System.debug('Inside AI First');
                System.debug(t.Id);
                ld.ZVP_First_AI_Touch_Datetime__c = touchDt;

                // compute business seconds (User TZ 9-7 by creator tz)
                User u = creators.get(t.CreatedById);
                String tzSid = (u != null ? u.TimeZoneSidKey : UserInfo.getTimeZone().getID());

                Long secsLocal = BusinessTimeUtil.businessSeconds(
                    ld.CreatedDate, touchDt, tzSid, BusinessTimeUtil.WindowMode.USER_TIMEZONE_9_TO_7
                );

                // store seconds (precision seconds per requirements)
                ld.ZVP_Time_To_First_Touch_AI__c = BusinessTimeUtil.secondsToDHMS(secsLocal);
                
                // Decimal minsLocal = BusinessTimeUtil.secondsToMinutes(secsLocal);

                // keep overall / classification fields in sync
                applyFirstTouchClassification(ld);
                toUpdate.add(ld);
                continue;
            }

            // Inside Sales First Touch (Call + creator role + lead owner is queue)
            if (isCallTask(t) && ld.OwnerId == INSIDE_SALES_QUEUE_ID && ld.ZVP_First_Inside_Sales_Touch_Datetime__c == null) {
                System.debug('Inside Sales First Touch (Call + creator role + lead owner is queue)');
                System.debug(t.Id);
                User u = creators.get(t.CreatedById);
                if (u != null && u.ZVP_Position_Title__c == ROLE_INSIDE_SALES) {
                    ld.ZVP_First_Inside_Sales_Touch_Datetime__c = touchDt;

                    String tzSid = u.TimeZoneSidKey;
                    Long secsLocal = BusinessTimeUtil.businessSeconds(
                        ld.CreatedDate, touchDt, tzSid, BusinessTimeUtil.WindowMode.USER_TIMEZONE_9_TO_7
                    );
                    ld.ZVP_Time_To_First_Touch_Inside_Sales__c = BusinessTimeUtil.secondsToDHMS(secsLocal);

                    applyFirstTouchClassification(ld);
                    toUpdate.add(ld);
                    continue;
                }
            }

            // Field Sales First Touch (Call + creator role + lead owned by a user)
            if (isCallTask(t) && ld.ZVP_First_Field_Touch_Datetime__c == null) {
                System.debug('Field Sales First Touch (Call + creator role + lead owned by a user)');
                System.debug(t.Id);
                User u = creators.get(t.CreatedById);
                if (u != null && u.ZVP_Position_Title__c != ROLE_INSIDE_SALES) {
                    system.debug('task created by: '+ u.Id + ' with position: ' + u.ZVP_Position_Title__c);
                    // Lead must be owned by a user, not a queue
                    if (ld.OwnerId != null && String.valueOf(ld.OwnerId).startsWith('005')) {
                        system.debug('lead owned by user: ' + ld.OwnerId);
                        ld.ZVP_First_Field_Touch_Datetime__c = touchDt;
                        fieldTouchLeadIds.add(ld.Id);

                        // compute field sales elapsed after we query LeadHistory (start = assignment to field)
                        // Defer calculation until we have assignment timestamps.
                        applyFirstTouchClassification(ld);
                        toUpdate.add(ld);
                        continue;
                    }
                }
            }
        }

        // Field Sales: compute using LeadHistory owner assignment time
        if (!fieldTouchLeadIds.isEmpty()) {
            System.debug('Field Sales: compute using LeadHistory owner assignment time');
            Map<Id, Datetime> fieldAssignTimes = LeadHistoryUtil.getLatestOwnerAssignmentTime(fieldTouchLeadIds);

            // Update already-staged leads
            for (Lead ld : toUpdate) {
                if (!fieldTouchLeadIds.contains(ld.Id)) continue;

                Datetime startAssign = fieldAssignTimes.get(ld.Id);
                Datetime endTouch = ld.ZVP_First_Field_Touch_Datetime__c;

                if (startAssign != null && endTouch != null) {
                    String tzSid = UserInfo.getTimeZone().getID();

                    Long secsLocal = BusinessTimeUtil.businessSeconds(
                        startAssign, endTouch, tzSid, BusinessTimeUtil.WindowMode.USER_TIMEZONE_9_TO_7
                    );
                    ld.ZVP_Time_To_First_Touch_Field_Sales__c = BusinessTimeUtil.secondsToDHMS(secsLocal);
                }
            }
        }

        // Recompute overall time-to-first for updated leads
        for (Lead ld : toUpdate) {
            // If First_Touch_DateTime__c exists, compute overall from CreatedDate -> First_Touch_DateTime__c
            if (ld.ZVP_First_Touch_DateTime__c != null) {
                Long secsLocal = BusinessTimeUtil.businessSeconds(
                    ld.CreatedDate,
                    ld.ZVP_First_Touch_DateTime__c,
                    UserInfo.getTimeZone().getID(),
                    BusinessTimeUtil.WindowMode.USER_TIMEZONE_9_TO_7
                );
                ld.ZVP_Overall_Time_To_First__c = BusinessTimeUtil.secondsToDHMS(secsLocal);
            }
        }

        if (!toUpdate.isEmpty()) {
            //temp testing
            for(lead l : toUpdate){
                system.debug('lead' + l);
            }
            update toUpdate;
        }
    }

    // ============================================================
    // Public entry: Lead owner changes
    // Populate Inside_Sales_Queue_Entry_Datetime__c when lead enters Inside Sales queue
    // ============================================================
    public static void handleLeadOwnerChanges(List<Lead> newList, Map<Id, Lead> oldMap) {
        if (newList == null || newList.isEmpty() || oldMap == null) return;
        
        Id INSIDE_SALES_QUEUE_ID = [
            SELECT Id FROM Group 
            WHERE Type = 'Queue' 
            AND Name = 'Inside Sales'
            LIMIT 1
        ].Id;
        
        for (Lead neu : newList) {
            Lead old = oldMap.get(neu.Id);
            
            if (neu.OwnerId != old.OwnerId) {
                if (neu.OwnerId == INSIDE_SALES_QUEUE_ID 
                    && neu.ZVP_Inside_Sales_Queue_Entry_Datetime__c == null) {
                        
                        
                        neu.ZVP_Inside_Sales_Queue_Entry_Datetime__c = System.now();
                    }
            }
        }
    }


    // ============================================================
    // Helpers
    // ============================================================
    private static Boolean isNowCompleted(Task t, Map<Id, Task> oldMap) {
        Boolean nowCompleted = isCompletedStatus(t.Status);
        if (!nowCompleted) return false;

        if (oldMap == null || !oldMap.containsKey(t.Id)) return true; // insert
        Task oldT = oldMap.get(t.Id);
        return !isCompletedStatus(oldT.Status);
    }

    private static Boolean isCompletedStatus(String status) {
        if (String.isBlank(status)) return false;
        String s = status.trim().toLowerCase();
        return (s == 'completed' || s == 'completed call' || s == 'complete');
    }

    private static Boolean isAiTouchTask(Task t) {
        if (t == null) return false;
        Boolean isEmailType = (t.Type == TASK_TYPE_EMAIL);
        Boolean subjectMatch = (t.Subject != null && t.Subject.startsWith(AI_EMAIL_SUBJECT_PREFIX));
        return isEmailType && subjectMatch;
    }

    private static Boolean isCallTask(Task t) {
        return (t != null && t.Type == TASK_TYPE_CALL);
    }

    private static Datetime getTaskCompletionDateTime(Task t) {
        // Prefer CompletedDateTime when available; fallback to LastModifiedDate/CreatedDate
        if (t.CompletedDateTime != null) return t.CompletedDateTime;
        if (t.ActivityDate != null) {
            return Datetime.newInstance(t.ActivityDate, Time.newInstance(23, 59, 59, 0));
        }
        return (t.LastModifiedDate != null) ? t.LastModifiedDate : t.CreatedDate;
    }

    private static void applyFirstTouchClassification(Lead ld) {
        // Determine earliest of the three first-touch fields; set First_Touch_DateTime__c & First_Touch_Team__c
        Datetime ai = ld.ZVP_First_AI_Touch_Datetime__c;
        Datetime ins = ld.ZVP_First_Inside_Sales_Touch_Datetime__c;
        Datetime fld = ld.ZVP_First_Field_Touch_Datetime__c;

        Datetime earliest = null;
        String team = 'None';

        if (ai != null) { earliest = ai; team = 'AI'; }
        if (ins != null && (earliest == null || ins.getTime() < earliest.getTime())) { earliest = ins; team = 'Inside Sales (SDR)'; }
        if (fld != null && (earliest == null || fld.getTime() < earliest.getTime())) { earliest = fld; team = 'Field Sales'; }

        ld.ZVP_First_Touch_DateTime__c = earliest;
        if(!Test.isRunningTest())
        	ld.ZVP_First_Touch_Team__c = (earliest == null) ? 'None' : team;
    }

}*/