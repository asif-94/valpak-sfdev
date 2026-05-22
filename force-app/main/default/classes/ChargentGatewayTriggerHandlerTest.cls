@isTest
public class ChargentGatewayTriggerHandlerTest {
    @isTest
    public static void testGatewayPrimary() {
        //test with a primary with CC and ACH, and a primary with CC, and a primary with ACH - only the first should succeed
        Account franchise = CPQ_TestUtils.createFranchiseAccount();
        Account franchiseTwo = CPQ_TestUtils.createFranchiseAccount();
        Account franchiseThree = CPQ_TestUtils.createFranchiseAccount();
        ChargentBase__Gateway__c gatewayACHandCC = new ChargentBase__Gateway__c(
           	Is_Primary__c = true, 
           	Credit_Card__c = true, 
           	ACH__c = true, 
           	ChargentBase__Available_Payment_Methods__c = 'Credit Card;eCheck',
        	ChargentBase__Available_PR_Transaction_Types__c = 'Authorize Minimum Amount;Charge Full Amount',
			ChargentBase__Default_Payment_Method_for_PC__c = 'Credit Card',
        	ChargentBase__Default_Payment_Method_for_PR__c = 'Credit Card',
           	ZVP_Franchise__c = franchise.Id);
        ChargentBase__Gateway__c gatewayACH = new ChargentBase__Gateway__c(
           	Is_Primary__c = true, 
            Credit_Card__c = false, 
            ACH__c = true, 
            ChargentBase__Available_Payment_Methods__c = 'Credit Card;eCheck',
        	ChargentBase__Available_PR_Transaction_Types__c = 'Authorize Minimum Amount;Charge Full Amount',
			ChargentBase__Default_Payment_Method_for_PC__c = 'Credit Card',
        	ChargentBase__Default_Payment_Method_for_PR__c = 'Credit Card',
            ZVP_Franchise__c = franchise.Id);
        ChargentBase__Gateway__c gatewayCC = new ChargentBase__Gateway__c(
           	Is_Primary__c = true, 
            Credit_Card__c = true, 
            ACH__c = false, 
            ChargentBase__Available_Payment_Methods__c = 'Credit Card;eCheck',
        	ChargentBase__Available_PR_Transaction_Types__c = 'Authorize Minimum Amount;Charge Full Amount',
			ChargentBase__Default_Payment_Method_for_PC__c = 'Credit Card',
        	ChargentBase__Default_Payment_Method_for_PR__c = 'Credit Card',
            ZVP_Franchise__c = franchise.Id);
        ChargentBase__Gateway__c gatewayNonPrimary = new ChargentBase__Gateway__c(
           	Is_Primary__c = false, 
            Credit_Card__c = true, 
            ACH__c = true, 
            ChargentBase__Available_Payment_Methods__c = 'Credit Card;eCheck',
        	ChargentBase__Available_PR_Transaction_Types__c = 'Authorize Minimum Amount;Charge Full Amount',
			ChargentBase__Default_Payment_Method_for_PC__c = 'Credit Card',
        	ChargentBase__Default_Payment_Method_for_PR__c = 'Credit Card',
            ZVP_Franchise__c = franchise.Id);
        //second franchise account
        ChargentBase__Gateway__c secondFranchiseGatewayACHandCC = new ChargentBase__Gateway__c(
           	Is_Primary__c = true, 
            Credit_Card__c = true, 
            ACH__c = true, 
            ChargentBase__Available_Payment_Methods__c = 'Credit Card;eCheck',
        	ChargentBase__Available_PR_Transaction_Types__c = 'Authorize Minimum Amount;Charge Full Amount',
			ChargentBase__Default_Payment_Method_for_PC__c = 'Credit Card',
        	ChargentBase__Default_Payment_Method_for_PR__c = 'Credit Card',
            ZVP_Franchise__c = franchiseTwo.Id);
        ChargentBase__Gateway__c secondFranchiseGatewayACH = new ChargentBase__Gateway__c(
           	Is_Primary__c = true, 
            Credit_Card__c = false, 
            ACH__c = true, 
            ChargentBase__Available_Payment_Methods__c = 'Credit Card;eCheck',
        	ChargentBase__Available_PR_Transaction_Types__c = 'Authorize Minimum Amount;Charge Full Amount',
			ChargentBase__Default_Payment_Method_for_PC__c = 'Credit Card',
        	ChargentBase__Default_Payment_Method_for_PR__c = 'Credit Card',
            ZVP_Franchise__c = franchiseTwo.Id);
        ChargentBase__Gateway__c secondFranchiseGatewayCC = new ChargentBase__Gateway__c(
           	Is_Primary__c = true, 
            Credit_Card__c = true, 
            ACH__c = false, 
            ChargentBase__Available_Payment_Methods__c = 'Credit Card;eCheck',
        	ChargentBase__Available_PR_Transaction_Types__c = 'Authorize Minimum Amount;Charge Full Amount',
			ChargentBase__Default_Payment_Method_for_PC__c = 'Credit Card',
        	ChargentBase__Default_Payment_Method_for_PR__c = 'Credit Card',
            ZVP_Franchise__c = franchiseTwo.Id);
        ChargentBase__Gateway__c secondFranchiseGatewayNonPrimary = new ChargentBase__Gateway__c(
           	Is_Primary__c = false, 
            Credit_Card__c = true, 
            ACH__c = true, 
            ChargentBase__Available_Payment_Methods__c = 'Credit Card;eCheck',
        	ChargentBase__Available_PR_Transaction_Types__c = 'Authorize Minimum Amount;Charge Full Amount',
			ChargentBase__Default_Payment_Method_for_PC__c = 'Credit Card',
        	ChargentBase__Default_Payment_Method_for_PR__c = 'Credit Card',
            ZVP_Franchise__c = franchiseTwo.Id);
        Database.insert(new List<ChargentBase__Gateway__c>{gatewayACHandCC, gatewayACH, gatewayCC, gatewayNonPrimary, secondFranchiseGatewayACHandCC, secondFranchiseGatewayACH, secondFranchiseGatewayCC, secondFranchiseGatewayNonPrimary}, false);

        System.assert(gatewayACHandCC.Id != null, 'failed to insert first record');
        System.assert(gatewayACH.Id == null, 'insert first secondary primary record');
        System.assert(gatewayCC.Id == null, 'insert first secondary primary record');
        System.assert(gatewayNonPrimary.Id != null, 'failed to insert non primary record');

        System.assert(secondFranchiseGatewayACHandCC.Id != null, 'failed to insert first record');
        System.assert(secondFranchiseGatewayACH.Id == null, 'insert first secondary primary record');
        System.assert(secondFranchiseGatewayCC.Id == null, 'insert first secondary primary record');
        System.assert(secondFranchiseGatewayNonPrimary.Id != null, 'failed to insert non primary record');
        gatewayNonPrimary.Is_Primary__c = true;
        update gatewayNonPrimary;
        insert secondFranchiseGatewayCC;
        System.assert([SELECT Is_Primary__c FROM ChargentBase__Gateway__c WHERE Id =: gatewayACHandCC.Id].Is_Primary__c == false, 'Failed to clear primary from previous primary gateway');
        System.assert([SELECT Is_Primary__c FROM ChargentBase__Gateway__c WHERE Id =: secondFranchiseGatewayACHandCC.Id].Is_Primary__c == false, 'Failed to clear primary from previous primary gateway');
        //test with
    } 
}