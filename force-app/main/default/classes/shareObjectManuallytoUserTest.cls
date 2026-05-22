@isTest
public class shareObjectManuallytoUserTest {
 	
    @TestSetup
    static void setup() {
        Account f1 = TestFactory.CreateFranchiseAccount('9999');
        TestFactory.CreateFranchiseLead(f1,true);
    }

    @IsTest
    static void test_ShareLead() {

        Lead l1 = [select id, name from Lead Limit 1];
        User u1 = [select  id, Name , Profile_Name__c, UserRole.Name  
                    from User where IsActive = true and UserType = 'Standard' limit 1];

        Test.startTest();
        // THIS Is to Test Apex Manual Sharing //
        List<shareObjectManuallytoUser.objectShareRequest> lstreq = new List<shareObjectManuallytoUser.objectShareRequest>();

        shareObjectManuallytoUser.objectShareRequest req = new shareObjectManuallytoUser.objectShareRequest();
        req.shareObjectName = 'LeadShare';
        req.recordId = l1.id;
        req.userId = u1.id;     // UserInfo.getUserId();
        req.accesslevel = 'Read';
        req.parentIdFieldName = 'LeadId';
        req.accesslevelFieldName = 'LeadaccessLevel';
        lstreq.add(req);
        shareObjectManuallytoUser.shareObjectManuallytoUsers(lstreq);

        Test.stopTest();
    }
}