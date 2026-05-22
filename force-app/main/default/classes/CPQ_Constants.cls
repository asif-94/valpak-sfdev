/**
 * Created by austinturner on 2/21/18.
 * Last Modified By Adi Kantipudi ,  8/31/2018 12:18 PM
 */

public without sharing class CPQ_Constants {


    public static void testMethodForCoverage() {
    System.debug('This method is to allow 100% code coverage since variables don\'t count');
    }

    public static Boolean skipQuoteLineUpdatesFromNtaUpdates = false;

    public static final String OPP_STAGE_STARTS_W_CLOSED = 'Closed%';
    public static final String VALPAK_PRINT = 'Valpak Print';

    public static final String SINGLE_QUOTE = '\'';

    public static final String ORDER_TYPE_AMENDMENT = 'Amendment';
    public static final String QUOTE_LINE_TYPE_AMENDMENT = 'Amendment';

    public static final String QUOTE_STATUS_ACCEPTED = 'Accepted';
    public static final String QUOTE_STATUS_CANCELLED = 'Cancelled';
    public static final List<String> QUOTE_CLOSED_STATUSES = new List<String>{QUOTE_STATUS_ACCEPTED, QUOTE_STATUS_CANCELLED};
    public static final List<String> QUOTE_LOCK_DIST_CHANGES_STATUSES = new List<String>{QUOTE_STATUS_ACCEPTED, QUOTE_STATUS_CANCELLED};

    public static final String DIST_QUOTE_API_NAME = 'sbqq__quote__c';
    public static final String DIST_CONTRACT_API_NAME = 'contract';

    public static final String DIST_TYPE_LOCAL = 'Local';
    public static final String DIST_TYPE_OUTBOUND = 'Outbound';
    public static final String DIST_TYPE_BULK = 'Bulk';
    public static final String DIST_TYPE_SUPPLEMENTS = 'Supplements';
    public static final List<String> DIST_TYPE_TO_INCLUDE_VIEW_DIST = new List<String>{DIST_TYPE_LOCAL, DIST_TYPE_OUTBOUND, DIST_TYPE_BULK};


    // TODO: AFTER SUMMER 18 IS RELEASE TO ALL ORGS, THIS SHOULD BE ABLE TO BE REPLACED AND USE DEVELOEPR NAME INSTEAD OF LABEL
    // https://releasenotes.docs.salesforce.com/en-us/summer18/release-notes/rn_apex_developer_name.htm
    // SHOULD BE ABLE TO REPLACE getRecordTypeInfosByName WITH getRecordTypeInfosByDeveloperName AND MODIFY THE STRING TO THE DEVELOPER NAME
    // https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_methods_system_sobject_describe.htm#apex_methods_system_sobject_describe
    public static final Id cpqWorkingOppRecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('ZVP_Franchise_Opportunity').getRecordTypeId();
    public static final Id unlockedQuoteRecordTypeId = Schema.SObjectType.SBQQ__Quote__c.getRecordTypeInfosByDeveloperName().get('ZVP_Franchise_CPQ_Working_Quote').getRecordTypeId();
    public static final Id lockedQuoteRecordTypeId = Schema.SObjectType.SBQQ__Quote__c.getRecordTypeInfosByDeveloperName().get('ZVP_Franchise_CPQ_Locked_Quote').getRecordTypeId();

//    public static final Id cpqWorkingOppRecordTypeId = Util.getRecordType('ZVP_Franchise_Opportunity');
//    public static final Id unlockedQuoteRecordTypeId = Util.getRecordType('ZVP_Franchise_CPQ_Working_Quote');
//    public static final Id lockedQuoteRecordTypeId = Util.getRecordType('ZVP_Franchise_CPQ_Locked_Quote');


    public static final String INVOICE_STATUS_POSTED = 'Posted';
    public static final String INVOICE_STATUS_DRAFT = 'Draft';
    public static final String INVOICE_AR_STATUS_CREDIT_REBILLED = 'Cancel and Rebill';
    public static final String PAYMENT_STATUS_DRAFT = 'Draft';
    public static final String PAYMENT_STATUS_POSTED = 'Posted';
    public static final String CREDIT_MEMO_STATUS_POSTED = 'Posted';

    public static final String CHARGENT_TRANS_TYPE_AUTH = 'Authorization';
    public static final String CHARGENT_TRANS_TYPE_CHARGE = 'Charge';
    public static final String CHARGENT_TRANS_STATUS_APPROVED  = 'Approved';
    public static final String CHARGENT_TRANS_STATUS_VOID  = 'Void';
    public static final String CHARGENT_TRANS_STATUS_REFUND  = 'Refund';

    public static final String ALLOCATION_STATUS_ALLOCATION = 'Allocation';
    public static final String ALLOCATION_STATUS_UNALLOCATION = 'Unallocation';

    public static final String PMT_COLL_TYPE_STANDARD = 'Standard Payment';
    public static final String PMT_COLL_TYPE_RECURRING_FIXED = 'Recurring Fixed Amount';
    public static final String PMT_COLL_TYPE_AUTO_PAY_VARIABLE = 'Auto-Pay Variable Amount';
    public static final String PMT_COLL_TYPE_OTHER = 'Other (Manual)';


    public static final String BILLING_PMT_EV_ADD_ID_TO_TRANS = 'ADD_PMT_ID_TO_TRANSACTION';


    /** Used to determine which order statuses to avoid when updating on order charge amount with new invoice amoutn **/
    public static final Set<String> CHARGENT_ORDER_STATUS_TO_SKIP = new Set<String>{'Recurring', 'Stopped', 'Error'};

    public static final Map<String, String> CHARGENT_TRANS_CC_TO_SFB_CC = new Map<String, String>{
        'visa' => 'Visa',
        'mastercard' => 'Mastercard',
        'american express' => 'American Express',
        'amex' => 'American Express',
        'discover' => 'Discover'
    };

}