@isTest(SeeAllData=true)
public class TEST_PaymentReqLink {
 /*   
    public static blng__Payment__c createPayment() {
        blng__Payment__c payment = new blng__Payment__c();
        payment.blng__Account__c = '0011800000dT8sSAAS';
        payment.blng__Amount__c = 25;
        payment.blng__PaymentDate__c = Date.today();
        payment.blng__PaymentMode__c = 'External';
        payment.blng__PaymentType__c = 'Credit Card';
        payment.blng__Status__c = 'Draft';
        return payment;
    }

    @isTest
    public static void testRunAs() {
        
        User user = [SELECT Id FROM User WHERE alias = 'SFINT' LIMIT 1];
        
        System.runAs(user) {
            // The following code runs as user 'u'
            System.debug('Current User: ' + UserInfo.getUserName());
            System.debug('Current Profile: ' + UserInfo.getProfileId());
            
            List<blng__FinancePeriod__c> finPeriod = [SELECT Id, blng__LegalEntity__c FROM blng__FinancePeriod__c];
            System.debug('finPeriod: ' + finPeriod);
            insert createPayment();
        }
    }
 */   
}