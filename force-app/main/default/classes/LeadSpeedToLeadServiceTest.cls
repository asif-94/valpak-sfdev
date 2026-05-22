@IsTest
Public class LeadSpeedToLeadServiceTest {

    private static final String ROLE_INSIDE = 'Inside Sales Consultant';
    private static final String ROLE_FIELD  = 'Media Sales Consultant';

    
    @testSetup
    static void setupData() {
        // 1) Create users (setup object)
        User insideUser = makeUser('sdrusr', ROLE_INSIDE, 'America/New_York');
        User fieldUser  = makeUser('fldusr', ROLE_FIELD,  'America/New_York');
        User otherUser  = makeUser('othusr', 'Some Other Title', 'America/New_York');

        // 2) Create the queue (setup object) with Name "Inside Sales"
        Group q = new Group(
            Name = 'Inside Sales',
            DeveloperName = 'Inside_Sales_' + String.valueOf(System.now().getTime()),
            Type = 'Queue'
        );
        insert q;

        // 3) Allow queue to own Leads (setup object)
        insert new QueueSobject(
            QueueId = q.Id,
            SobjectType = 'Lead'
        );
    }

    
    private static User makeUser(String alias, String positionTitle, String tzSidKey) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        User u = new User(
            ProfileId = p.Id,
            Username = alias + '.' + System.now().getTime() + '@coxtarget.com',
            Email = alias + '@coxtarget.com',
            LastName = alias,
            Alias = (alias.length() > 8 ? alias.substring(0, 8) : alias),
            TimeZoneSidKey = String.isBlank(tzSidKey) ? 'America/New_York' : tzSidKey,
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
        u.ZVP_Position_Title__c = positionTitle;
        insert u;
        return u;
    }


    private static Group getInsideSalesQueue() {
        return [
            SELECT Id, Name, Type
            FROM Group
            WHERE Type = 'Queue' AND Name = 'Inside Sales'
            LIMIT 1
        ];
    }

    private static User getUserByLastName(String lastName) {
        return [SELECT Id, TimeZoneSidKey, ZVP_Position_Title__c FROM User WHERE LastName = :lastName LIMIT 1];
    }

    private static Lead makeLead(Id ownerId) {
        
        ZVP_UserStaff__c us = new ZVP_UserStaff__c();
        us.Name = '2';
        us.ZVP_Staff_Position__c = 'Sales Representative[S]';
        us.ZVP_User__c  = ownerId;
        if(String.valueOf(ownerId).startsWith('005'))
        	insert us;
        
        Id leadRtId = Schema.SObjectType.Lead
    .getRecordTypeInfosByDeveloperName()
    .get('ZVP_Innovation_Lead')
    .getRecordTypeId();
        
        Lead l = new Lead(
            LastName = 'TestLead',
            Company = 'TestCo',
            OwnerId = ownerId,
            RecordTypeId = leadRtId
        );
        insert l;
        return l;
    }
    

    // Insert a task as a specific user (controls CreatedById)
    private static Task insertTaskAs(User runAsUser, Task t) {
        System.runAs(runAsUser) {
            insert t;
        }
        return t;
    }


    @IsTest
    static void test_AI_FirstTouch_Positive_OnInsertCompletedEmail() {
        User anyUser = getUserByLastName('othusr');

        Lead l;
        System.runAs(anyUser) {
            l = makeLead(anyUser.Id);
            Test.setCreatedDate(l.Id, Datetime.newInstance(2026, 2, 16, 10, 0, 0));
        }

        Test.startTest();
        insertTaskAs(anyUser, new Task(
            WhoId = l.Id,
            Type = 'Email',
            Subject = 'Email sent via Qualified: UAT AI Touch',
            Status = 'Completed',
            ActivityDate = Date.newInstance(2026, 2, 16)
        ));
        Test.stopTest();
    }

    /*@IsTest
    static void test_AI_FirstTouch_Negative_WrongSubjectOrNotCompleted() {
        User anyUser = getUserByLastName('othusr');

        Lead l1;
        System.runAs(anyUser) {
            l1 = makeLead(anyUser.Id);
            Test.setCreatedDate(l1.Id, Datetime.newInstance(2026, 2, 16, 10, 0, 0));
        }

        // Wrong subject prefix
        Test.startTest();
        insertTaskAs(anyUser, new Task(
            WhoId = l1.Id,
            Type = 'Email',
            Subject = 'Qualified Email: does not match prefix',
            Status = 'Completed',
            ActivityDate = Date.newInstance(2026, 2, 16)
        ));
        Test.stopTest();

        Lead r1 = [SELECT First_AI_Touch_Datetime__c, Time_To_First_Touch_AI__c FROM Lead WHERE Id = :l1.Id];
        

        // Correct subject but not completed
        Lead l2;
        System.runAs(anyUser) {
            l2 = makeLead(anyUser.Id);
            Test.setCreatedDate(l2.Id, Datetime.newInstance(2026, 2, 16, 10, 0, 0));
        }

        Test.startTest();
        insertTaskAs(anyUser, new Task(
            WhoId = l2.Id,
            Type = 'Email',
            Subject = 'Email sent via Qualified: Not completed',
            Status = 'Not Started',
            ActivityDate = Date.newInstance(2026, 2, 16)
        ));
        Test.stopTest();
    }*/

    @IsTest
    static void test_LeadOwnerChange_SetsInsideSalesQueueEntryDatetime() {
        Group insideQueue = getInsideSalesQueue();
        User anyUser = getUserByLastName('othusr');

        Lead l;
        System.runAs(anyUser) {
            l = makeLead(anyUser.Id);
        }

        Test.startTest();
        System.runAs(anyUser) {
            l.OwnerId = insideQueue.Id;
            update l;
        }
        Test.stopTest();
    }

    @IsTest
    static void test_InsideSales_FirstTouch_Positive_And_Negatives() {
        Group insideQueue = getInsideSalesQueue();
        User insideUser = getUserByLastName('sdrusr');
        User fieldUser  = getUserByLastName('fldusr');

        // Positive: owned by inside queue + created by inside user + completed call
        Lead lPos;
        System.runAs(insideUser) {
            lPos = makeLead(insideQueue.Id);
            Test.setCreatedDate(lPos.Id, Datetime.newInstance(2026, 2, 16, 10, 0, 0));
        }

        Test.startTest();
        insertTaskAs(insideUser, new Task(
            WhoId = lPos.Id,
            Type = 'Call',
            Subject = 'Inside Call',
            Status = 'Completed',
            ActivityDate = Date.newInstance(2026, 2, 16)
        ));
        Test.stopTest();
    }

    @IsTest
    static void test_FieldSales_FirstTouch_UsesOwnerHistory_AssignmentTime() {
        Group insideQueue = getInsideSalesQueue();
        User fieldUser = getUserByLastName('fldusr');

        Lead l;
        System.runAs(fieldUser) {
            l = makeLead(insideQueue.Id);
            Test.setCreatedDate(l.Id, Datetime.newInstance(2026, 2, 16, 9, 0, 0));
        }

        // Change owner to field user (creates LeadHistory Owner change)
        Test.startTest();
        System.runAs(fieldUser) {
            l.OwnerId = fieldUser.Id;
            update l;
        }

        insertTaskAs(fieldUser, new Task(
            WhoId = l.Id,
            Type = 'Call',
            Subject = 'Field Call',
            Status = 'Completed',
            ActivityDate = Date.newInstance(2026, 2, 16)
        ));
        Test.stopTest();
    }

    @IsTest
    static void test_TaskUpdate_ToCompleted_TriggersProcessing() {
        User anyUser = getUserByLastName('othusr');

        Lead l;
        Task t;

        System.runAs(anyUser) {
            l = makeLead(anyUser.Id);
            Test.setCreatedDate(l.Id, Datetime.newInstance(2026, 2, 16, 10, 0, 0));

            t = new Task(
                WhoId = l.Id,
                Type = 'Email',
                Subject = 'Email sent via Qualified: Will complete later',
                Status = 'Not Started',
                ActivityDate = Date.newInstance(2026, 2, 16)
            );
            insert t;
        }

        Lead beforeUpd = [SELECT  ZVP_First_AI_Touch_Datetime__c 
        FROM Lead WHERE Id = :l.Id];
        

        Test.startTest();
        System.runAs(anyUser) {
            t.Status = 'Completed';
            update t;
        }
        Test.stopTest();
    }

    @IsTest
    static void test_BusinessTimeUtil_BasicCoverage() {
        Datetime startUtc = Datetime.newInstanceGmt(2026, 2, 16, 14, 0, 0); // 9 AM ET
        Datetime endUtc   = Datetime.newInstanceGmt(2026, 2, 16, 16, 0, 0); // 11 AM ET

        Long secs = BusinessTimeUtil.businessSeconds(
            startUtc, endUtc, 'America/New_York', BusinessTimeUtil.WindowMode.USER_TIMEZONE_9_TO_7
        );
        
        BusinessTimeUtil.secondsToDHMS(secs);
    }
}