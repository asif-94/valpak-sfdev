@isTest
private class DeadlineCalendarControllerTest {
@TestSetup
    static void setup() {
        Test.startTest();

       Account f1 = TestFactory.CreateFranchiseAccount('9999');


			ZVP_Zip_Code__c z1 = new ZVP_Zip_Code__c(); 
			z1.Name = '33761';
			z1.ZVP_State__c = 'FL';
			Z1.ZVP_City__c = 'Largo';
			z1.ZVP_Franchise__c = f1.id;
			insert z1;
            

			ZVP_FranchiseNTA__c nta1 = new ZVP_FranchiseNTA__c();
			nta1.ZVP_Franchise__c = f1.id;
			nta1.ZVP_NTA__c = 'AA';
			nta1.ZVP_Active__c = true;
			nta1.ZVP_PrimaryZip__c = '33761';
			nta1.ZVP_NTA_Name__c = 'Test AA Largo';
			insert nta1;

            ZVP_Job__c job = new ZVP_Job__c();
            job.Name = '661166';
            job.ZVP_MailDate__c = system.today().addDays(20);
            job.ZVP_Franchise__c = f1.id;
            insert job;

            ZVP_JobNTA__c jobNta = new ZVP_JobNTA__c();
            jobNta.ZVP_Job__c = job.id;
            jobNta.ZVP_FranchiseNTA_Lookup__c = nta1.id;
            jobNta.Name = '661166-AA';
            insert jobNta;

            List<ZVP_JobDeadline__c> deadlines = new List<ZVP_JobDeadline__c>();
            Integer dlnId = 50; 
           
            do {
                ZVP_JobDeadline__c deadline = new ZVP_JobDeadline__c();
                deadline.ZVP_Job__c = job.id;
            deadline.ZVP_Dln_DT__c = system.today().addDays(10);
            deadline.ZVP_DLN_ID__c = dlnId.format();
            deadline.Name = 'Test Deadline';
            deadlines.add(deadline);
                dlnId++;
                
            } while (dlnId<90);
            
            
            insert deadlines;

       // Solo Cal Event
            Calendar testCalendar = [
            SELECT Id FROM Calendar WHERE Name = 'ZVP_C3-Solo Schedule' LIMIT 1
        ];
        system.debug('testCalendar:' + testCalendar);

        Event evt = new Event(
            Subject = 'Solo Live Event',
            Description = 'This is a test event',
            StartDateTime = System.Today().addDays(5),
            EndDateTime = System.Today().addDays(5),
            OwnerId = testCalendar.Id ,
            IsAllDayEvent = false,
            Location = 'Vendor'
        );
        insert evt;

        Test.stopTest();
        
    }
    @isTest
    static void myUnitTest() {
        // Solo Cal Event
            Calendar testCalendar = [
            SELECT Id FROM Calendar WHERE Name = 'ZVP_C2-Solo Life Event Schedule' LIMIT 1
        ];
        system.debug('testCalendar:' + testCalendar);

        Event evt = new Event(
            Subject = 'Solo Live Event 2',
            StartDateTime = System.Today().addDays(10),
            DurationInMinutes = 30,
            OwnerId = testCalendar.Id 
        );
        insert evt;
        system.debug('evts:' + [Select Id ,StartDateTime,Subject, EndDate,  Owner.Name  FROM Event where ZVP_Owner_Name__c like 'ZVP_C%Schedule%']);

        Test.startTest();
        DeadlineCalendarController.getDeadlines(system.today(), System.today().addDays(365), true, true, true);
        Test.stopTest();
    }
}