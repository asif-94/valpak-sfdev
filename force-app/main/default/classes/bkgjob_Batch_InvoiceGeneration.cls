/**
 * Created by pmelech on 10/17/2019.
 */

public without sharing class bkgjob_Batch_InvoiceGeneration
        implements Database.batchable<SOBject>, Database.Stateful{

    public Database.QueryLocator Start(Database.BatchableContext bc){
        String query =
                'Select Id, Name, ZVP_Related_Record_Id__c, ZVP_Queue_Type__c,ZVP_Action_Type__c, ' +
                ' ZVP_Data_Param_1__c, Status__c,  ' +
                ' ZVP_Process_Attempts__c, ZVP_Sent_Timestamp__c from ZVP_QO_INTERFACE__c' +
                ' where ZVP_Queue_Type__c = \'Invoice\' ' +
                ' and Status__c in (\'NEW\', \'REPROCESS\') ' +
                ' order by CreatedDate, ZVP_Queue_Type__c';
        system.debug('Query: ' + query);
        return Database.getQueryLocator(query);
    }

    public void Execute(Database.BatchableContext bc, List<ZVP_QO_INTERFACE__c> outQueues ){
        ProcessQueueRecords(outQueues);
    }

    @TestVisible
    private void ProcessQueueRecords(List<ZVP_QO_INTERFACE__c> outQueues) {
        List<Id> invoiceIds = new List<Id>();
        for (ZVP_QO_INTERFACE__c outQueue : outQueues) {
            invoiceIds.add(outQueue.ZVP_Related_Record_Id__c);
        }

        Map<Id, blng__Invoice__c> invoicesMap = new Map<Id, blng__Invoice__c>([
                SELECT Id, ZVP_Mass_Action_Process__c, ZVP_Invoice_Delivery_Method__c, blng__Balance__c, blng__Account__c, Name, ZVP_Payment_Request__c, ZVP_Payment_Request__r.ZVP_Request_Status__c,
                        blng__Account__r.Id, blng__Account__r.Name, blng__Account__r.blng__BillToContact__c, blng__Account__r.blng__BillToContact__r.Email, 
                        blng__Account__r.ZVP_Billing_Contact_Email_Addresses__c, blng__Account__r.Owner.Name, blng__Account__r.Owner.Email, blng__Account__r.ZVP_Franchise__r.ZVP_Account_Control__c,
                        blng__Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Invoice_From_Contact__r.Email, blng__Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Invoice_From_Contact__r.Name,
                        blng__Account__r.ZVP_Include_Account_Owner_Billing_Emails__c
                FROM blng__Invoice__c
                WHERE Id IN :invoiceIds
        ]);

     	List<ContentVersion> contentVersions = new List<ContentVersion>();
        List<ContentDocumentLink> contentDocLinks = new List<ContentDocumentLink>();
        List<blng__Invoice__c> invoicesToUpdate = new List<blng__Invoice__c>();
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
        Map<Id, List<ZVP_QO_INTERFACE__c>> outQueuesForPrintByAccountControlId = new Map<Id, List<ZVP_QO_INTERFACE__c>>();


        //process out queues
        for (ZVP_QO_INTERFACE__c outQueue : outQueues) {
            blng__Invoice__c invoice = invoicesMap.get(outQueue.ZVP_Related_Record_Id__c);
   
            try {
                SetOutQueueInProcess(outQueue);

				ProcessSingleInvoice(invoice, outQueue, contentVersions, emails);
                
                if (invoice.ZVP_Mass_Action_Process__c == 'Print') {
                    List<ZVP_QO_INTERFACE__c> outQueuesForPrint = outQueuesForPrintByAccountControlId.remove(invoice.blng__Account__r.ZVP_Franchise__r.ZVP_Account_Control__c);
                    if (outQueuesForPrint == null) {
                        outQueuesForPrint = new List<ZVP_QO_INTERFACE__c>();
                    }
                    outQueuesForPrint.add(outQueue);

                    outQueuesForPrintByAccountControlId.put(invoice.blng__Account__r.ZVP_Franchise__r.ZVP_Account_Control__c, outQueuesForPrint);
                } 

                invoicesToUpdate.add(MarkInvoiceComplete(invoice));
            } catch (Exception e) {
                System.debug('Error processing outQueue: ' + outQueue.Id + '. ' + e.getStackTraceString());
                SetOutQueueError(outQueue, e.getMessage(), invoice);
            }
        }

    	contentVersions.addAll(ProcessBulkPrint(outQueuesForPrintByAccountControlId));

        if(contentversions.size() > 0){
            insert contentversions;
            //create contentdoc links WIP
            set<Id> contentVerIds = CPQ_Utils.getIdSetFromList(contentversions, 'Id');
            list<ContentVersion> newVersions = [SELECT Id, ContentDocumentId, Description FROM ContentVersion WHERE Id IN: contentVerIds];
            for(ContentVersion cv : newVersions){
                system.debug('content doc id: ' + cv.ContentDocumentId);
                contentDocLinks.add(createSFFileLinks(cv.ContentDocumentId, (ID)cv.Description));
            }
            insert contentDocLinks;
        }
        if (emails.size() > 0) {
            List<Messaging.SendEmailResult> results = Messaging.sendEmail(emails);
        }
        if (outQueues.size() > 0) {
            update outQueues;
        }
        if (invoicesToUpdate.size() > 0) {
            update invoicesToUpdate;
        }
    }

    private void ProcessSingleInvoice(blng__Invoice__c invoice, ZVP_QO_INTERFACE__c outQueue, List<ContentVersion> contentVersions, List<Messaging.SingleEmailMessage> emails) {
        system.debug('ProcessSingleInvoice');
        //temp testing
        system.debug('invoice: ' + invoice.Id + ' payment request: ' + invoice.ZVP_Payment_Request__c + ' PR status: ' + invoice.ZVP_Payment_Request__r.ZVP_Request_Status__c);
        Blob body = GetPDFBody(new Set<Id> {outQueue.ZVP_Related_Record_Id__c}, Page.InvoiceDocument);
     	contentVersions.add(CreateSFFile(body, outQueue.ZVP_Related_Record_Id__c, 'Invoice'));
        if (invoice.ZVP_Mass_Action_Process__c == 'Email') {
            Messaging.SingleEmailMessage emailMessage = CreateEmailMsg(invoice.blng__Account__r, body, outQueue, invoice);
            if(emailMessage != null){
                emails.add(emailMessage);
                SetOutQueueSuccess(outQueue);
            }
        }else{
            SetOutQueueSuccess(outQueue);
        }

    }

    private Blob GetPDFBody(Set<Id> recordIds, PageReference outputPDF) {
        system.debug('GetPDFBody');
        outputpdf.getParameters().put('Ids', json.serialize(recordIds));
        outputpdf.getParameters().put('renderType', 'pdf');
        Blob body;
        if(Test.isRunningTest()) {
            body = blob.valueOf('Unit.Test');
        } else {
            body = outputpdf.getContent();
        }

        return body;
    }

            /*
    private Attachment CreateSFAttachment(Blob body, Id parentId, String name) {
        Attachment attach = new Attachment();
        attach.Body = body;
        attach.Name = name;
        attach.IsPrivate = false;
        attach.ParentId = parentId;

        return attach;
    }
*/            
	private ContentVersion createSFFile(Blob body, Id parentId, String name){
    	ContentVersion conVer = new ContentVersion();
        conVer.ContentLocation = 'S'; // S specify this document is in SF, use E for external files
        conVer.Description = parentId;
        conVer.PathOnClient = name + '.pdf'; // The files name, extension is very important here which will help the file in preview.
        conVer.Title = name; // Display name of the files
        conVer.VersionData = body; // Blob
        return conVer;
    }        

	private ContentDocumentLink createSFFileLinks(Id contentDocId, Id parentRecordId){
      	//Create ContentDocumentLink
        ContentDocumentLink cDe = new ContentDocumentLink();
        cDe.ContentDocumentId = contentDocId;
        cDe.LinkedEntityId = parentRecordId; // you can use objectId,GroupId etc
        cDe.ShareType = 'V'; // Inferred permission, checkout description of ContentDocumentLink object for more details
        cDe.Visibility = 'AllUsers';
        return cDe;          
    }
                
    private Messaging.SingleEmailMessage CreateEmailMsg(Account clientAccount, Blob body, ZVP_QO_INTERFACE__c outQueue, blng__Invoice__c invoice) {
        // Validate account data for emailing
        if(! ValidateEmailing(clientAccount, outQueue, invoice)){
            return null;
        }

        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        EmailTemplate et = util.getEmailtemplateByDevName('Invoice');

        mail.setTargetObjectId(clientAccount.blng__BillToContact__c);
        mail.setTemplateId(et.id);
        mail.setWhatId(clientAccount.id);
        mail.setBccSender(false);
        mail.setUseSignature(false);
        mail.setSaveAsActivity(false);
        mail.setTreatTargetObjectAsRecipient(false);
        mail.setToAddresses(new List<String>{clientAccount.blng__BillToContact__r.Email});

        // If Account Control ZVP_Invoice_From_Contact__c is null, use account owner
        if(clientAccount.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Invoice_From_Contact__r == null){
            mail.setReplyTo(clientAccount.Owner.Email);
            mail.setSenderDisplayName(clientAccount.Owner.Name);
        }else{
            mail.setReplyTo(clientAccount.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Invoice_From_Contact__r.Email);
            mail.setSenderDisplayName(clientAccount.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Invoice_From_Contact__r.Name);
        }

        list<string> ccAddresses = new list<string>();
        if(clientAccount.ZVP_Include_Account_Owner_Billing_Emails__c == true){
            ccAddresses.add(clientAccount.Owner.Email);
        }
        if (clientAccount.ZVP_Billing_Contact_Email_Addresses__c <> null) {
            ccAddresses.addAll(clientAccount.ZVP_Billing_Contact_Email_Addresses__c.split(','));
        }
        if (ccAddresses.size() > 0) {
            mail.setCcAddresses(ccAddresses);
        } 
        

        Messaging.EmailFileAttachment EmailAttach = new Messaging.EmailFileAttachment();
        EmailAttach.setContentType('application/pdf');
        EmailAttach.setFileName(clientAccount.Name.replaceall(' ', '-') + outQueue.ZVP_Action_Type__c.replaceAll('Email', '') + '.pdf');
        EmailAttach.setInline(false);
        EmailAttach.Body = body;

        mail.setFileAttachments(new Messaging.EmailFileAttachment[]{EmailAttach});

        return mail;
    }

    private Boolean ValidateEmailing(Account clientAccount, ZVP_QO_INTERFACE__c outQueue, blng__Invoice__c invoice) {
        Boolean valid = true;

        if (clientAccount.blng__BillToContact__c == null) {
            SetOutQueueError(outQueue, 'No Bill to Contact', invoice);
            valid = false;
        }

        if (clientAccount.blng__BillToContact__r.Email == null) {
            SetOutQueueError(outQueue, 'No Bill to Contact Email Address', invoice);
            valid = false;
        }

        return valid;
    }

    private List<ContentVersion> ProcessBulkPrint(Map<Id, List<ZVP_QO_INTERFACE__c>> outQueuesForPrintByAccountControlId){
        List<ContentVersion> results = new List<ContentVersion>();

        for(Id accountControlId : outQueuesForPrintByAccountControlId.keySet()){
            Set<Id> invoiceIds = new Set<Id>();

            for(ZVP_QO_INTERFACE__c outQueue : outQueuesForPrintByAccountControlId.get(accountControlId)){
                invoiceIds.add(outQueue.ZVP_Related_Record_Id__c);
            }

            Blob body = GetPDFBody(invoiceIds, Page.InvoiceDocument);
            results.add(CreateSFFile(body, accountControlId, 'Invoice'));

            for(ZVP_QO_INTERFACE__c outQueue : outQueuesForPrintByAccountControlId.get(accountControlId)){
                SetOutQueueSuccess(outQueue);
            }
        }

        return results;
    }

    private blng__Invoice__c MarkInvoiceComplete(blng__Invoice__c invoice){
        invoice.ZVP_Mass_Action_Process__c = null;
        invoice.ZVP_Sent__c = true;
        invoice.ZVP_Invoice_Sent_Date__c = Date.today();
        invoice.ZVP_Processed_Timestamp__c = Datetime.now();
        invoice.ZVP_Processing_Status__c = 'Processed';
        return invoice;
    }

    private void SetOutQueueInProcess(ZVP_QO_INTERFACE__c outQueue) {
        System.debug('Invoice Document process started for: ' + outQueue.ZVP_Related_Record_Id__c);
        outQueue.ZVP_Process_Attempts__c++;
        outQueue.Status__c = 'PARTIAL';
    }

    private void SetOutQueueSuccess(ZVP_QO_INTERFACE__c outQueue) {
        System.debug('Invoice Document process successful for: ' + outQueue.ZVP_Related_Record_Id__c);
        outQueue.Status__c = 'SUCCESS';
        outQueue.ZVP_Error_Message__c = '';
        outQueue.ZVP_Sent_Timestamp__c = system.now();
    }

    private void SetOutQueueError(ZVP_QO_INTERFACE__c outQueue, String errMsg, blng__Invoice__c invoice) {
        System.debug('Invoice Document process error for: ' + outQueue.ZVP_Related_Record_Id__c + ' - ErrMsg: ' + errMsg);
        outQueue.Status__c = 'ERROR';
        outQueue.ZVP_Error_Message__c = errMsg;
        invoice.ZVP_Mass_Action_Process__c = null;
        invoice.ZVP_Processing_Status__c = 'Error';
    }


    public void Finish(Database.BatchableContext bc) {

    }
}