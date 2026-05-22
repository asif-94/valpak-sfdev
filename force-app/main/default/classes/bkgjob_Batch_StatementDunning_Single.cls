/**
 * Created by akantipu on 4/26/2019.
 */
/* This is Batch Class which will generate Statements and Dunning Letters and Process the Requests from Outqueue */
public without sharing class bkgjob_Batch_StatementDunning_Single
                    implements Database.batchable<SObject> , Database.Stateful, Schedulable  {

    public Integer c_noofAccts_in_single_pdf = 100; // Create 1 PDF for this many max Accounts
    public String query;
    public List<ZVP_QO_INTERFACE__c> lstOqPrn = new List<ZVP_QO_INTERFACE__c>();

    public class MyException extends Exception {}

    public bkgjob_Batch_StatementDunning_Single() {
        query =   'Select Id, Name, ZVP_Related_Record_Id__c, ZVP_Queue_Type__c,ZVP_Action_Type__c, ' +
                    ' ZVP_Data_Param_1__c, Status__c,  ' +
                ' ZVP_Process_Attempts__c, ZVP_Sent_Timestamp__c from ZVP_QO_INTERFACE__c' +
                ' where ( ZVP_Queue_Type__c = \'Statement\'  or  ZVP_Queue_Type__c = \'Dunning\' ) ' +
                'and Status__c in (\'NEW\', \'REPROCESS\', \'PARTIAL\') ' +
                ' order by CreatedDate, ZVP_Queue_Type__c' ;
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

    public void execute(SchedulableContext sc) {
        Database.executeBatch(new bkgjob_Batch_StatementDunning_Single(), 1);
    }


    public void execute(Database.BatchableContext BC, List<ZVP_QO_INTERFACE__c> lstoq ) {


        List<Account> lstacct = new List<Account>();
        List<Attachment> lstAtt = new List<Attachment>();
        EmailTemplate et = new EmailTemplate();
        String Err_Email_Text = null;
        List<Messaging.SingleEmailMessage> lstEmails = new List<Messaging.SingleEmailMessage>();

        system.debug('Batch Execute:' + lstoq);
        if (lstoq.size() == 0) return;

        Set<id> oqIds = cpq_utils.getIdSetFromList(lstoq, 'Id');

        Set<id> ActIds = cpq_utils.getIdSetFromList(lstoq, 'ZVP_Related_Record_Id__c');
        Set<id> ProcessIds = New Set<Id>();
        system.debug('Account Ids:' + ActIds);
        Map<ID, Account> mapAcct = new Map<ID, Account>([
                SELECT Id, Name, ZVP_External_ID__c,
                        ZVP_Email__c, ZVP_Mass_Action_Statement__c, ZVP_Mass_Action_Dunning__c,
                        ZVP_Mass_Action_Process__c,
                        Owner.Name, Owner.Email,
                        blng__BillToContact__c, blng__BillToContact__r.Email,
                        ZVP_Billing_Contact_Email_Addresses__c,
                        ZVP_AR_Contact_Email__c, ZVP_AR_Contact_Name__c,
                        ZVP_Last_Statement_Sent__c, ZVP_Include_Account_Owner_Billing_Emails__c,
                        ZVP_Last_Dunning_30__c, ZVP_Last_Dunning_60__c, ZVP_Last_Dunning_90__c, ZVP_Last_Dunning_Final__c
                FROM Account
                where id in :ActIds
        ]);


        for (ZVP_QO_INTERFACE__c ma : lstoq) {

            id accountId = ma.ZVP_Related_Record_Id__c;

            // Partial Success Process only Bulk Generation, Single process Already Completed
            if (ma.Status__c == 'PARTIAL') {
                lstOqPrn.add(ma);
                Continue;
            }


            // First Reserve the Email, If not able to then Skip to Process, so it will be in Queue
            if (ma.ZVP_Action_Type__c.contains('Email')) {
                try {
                    Messaging.reserveSingleEmailCapacity(lstEmails.size() + 1);
                } catch (Exception e) {

                    System.debug('You have used up your daily allowance of emails');
                    continue;
                }
            }

            // Skip this Account If Already Processed Once in this Session
            if (ProcessIds.add(accountid) == false) continue; //what if both statement and dunning called


            Account a = mapAcct.get(accountid);

            PageReference outputpdf;
            Blob body;
            // Call VF 1 PDF Output per Acct only When Email or Dunning Print
        //    if (ma.ZVP_Action_Type__c.contains('Email') || 
        //        (ma.ZVP_Action_Type__c.contains('Print') && ma.ZVP_Queue_Type__c == 'Dunning')) {

                try {
                    outputpdf = Page.StatementsDunningDocument;
                    outputpdf.getParameters().put('Id', a.id);
                    outputpdf.getParameters().put('queueType', ma.ZVP_Queue_Type__c);
                    outputpdf.getParameters().put('actionType', ma.ZVP_Action_Type__c);
                    outputpdf.getParameters().put('renderType', 'pdf');
                    System.debug('outputpdfurl: ' + outputpdf.getUrl());
                    if(test.isRunningTest()){
                        body = blob.valueof('testing');
                    } else{
                        body = outputpdf.getContentAsPDF();
                    }

                    // Raise Forceful Error to Test Error Message Emaisl
                 //  Util.ForceRaiseError('Error Generating Account Statement/Dunning PDF or Other Error-Test');

                } catch (VisualforceException e) {
                    //body = Blob.valueOf('Error Generating Account Statement/Dunning PDF');
                    ma.Status__c = 'ERROR';
                    ma.ZVP_Error_Message__c =  'Error Generating Account Statement/Dunning PDF' + e.getMessage();

                }
                catch (Exception e) {
                    //body = Blob.valueOf('Error Generating Account Statement/Dunning PDF or Other Error');
                    ma.Status__c = 'ERROR';
                    ma.ZVP_Error_Message__c =  e.getMessage();
                }
        //    }           // Render VF Page only


            // Send Email to Required Addresses for any Statement or Dunning
            if (ma.ZVP_Action_Type__c.contains('Email')) {
                Messaging.EmailFileAttachment EmailAttach = new Messaging.EmailFileAttachment();
             //   if(ma.ZVP_Queue_Type__c == 'Statement'){
                    
                    EmailAttach.setContentType('application/pdf');
                    EmailAttach.setFileName(a.Name.replaceall(' ', '-') +
                            ma.ZVP_Action_Type__c.replaceAll('Email', '') + '.pdf');
                    EmailAttach.setInline(false);
                    EmailAttach.Body = body;
             //   }

                if (ma.ZVP_Action_Type__c.contains('Dunning')) {
                    if (ma.ZVP_Action_Type__c.contains('30+ Days'))
                        et = util.getEmailtemplateByDevName('X30_Day_Dunning_Email');
                    if (ma.ZVP_Action_Type__c.contains('60+ Days'))
                        et = util.getEmailtemplateByDevName('X60_Day_Dunning_Email');
                    if (ma.ZVP_Action_Type__c.contains('90+ Days'))
                        et = util.getEmailtemplateByDevName('X90_Day_Dunning_Email');
                    if (ma.ZVP_Action_Type__c.contains('Final'))
                        et = util.getEmailtemplateByDevName('Final_Dunning_Email');
                } else {
                    et = util.getEmailtemplateByDevName('Statement');
                }

                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                mail.setTargetObjectId(a.blng__BillToContact__c);
                mail.setTemplateId(et.id);
                mail.setWhatId(a.id);
                mail.setBccSender(false);
                mail.setUseSignature(false);

                if (a.blng__BillToContact__r.Email <> null){
                    mail.setToAddresses(new List<String>{ a.blng__BillToContact__r.Email });
                }

                else {
                    ma.ZVP_Error_Message__c =  'No Bill to Contact Email Address';
                    ma.Status__c = 'ERROR';
                }

                if (a.blng__BillToContact__c == null ) {
                    ma.ZVP_Error_Message__c =  'No Bill to Contact';
                    ma.Status__c = 'ERROR';
                }

                //reps can add themselves for CC on statements only
                list<string> ccAddresses = new list<string>();
                if((a.ZVP_Include_Account_Owner_Billing_Emails__c == true && ma.ZVP_Action_Type__c.contains('Statement')) || ma.ZVP_Action_Type__c.contains('Dunning')){
                    ccAddresses.add(a.Owner.Email);
                }
                if (a.ZVP_Billing_Contact_Email_Addresses__c <> null) {
                    ccAddresses.addAll(a.ZVP_Billing_Contact_Email_Addresses__c.split(','));
                }
                if (ccAddresses.size() > 0) {
                    mail.setCcAddresses(ccAddresses);
                }

                mail.setReplyTo(a.ZVP_AR_Contact_Email__c);
                mail.setSenderDisplayName(a.ZVP_AR_Contact_Name__c);
                mail.setSaveAsActivity(true);
                mail.setTreatTargetObjectAsRecipient(false);

                mail.setFileAttachments(new Messaging.EmailFileAttachment[]{ EmailAttach  });

                if ( ma.Status__c <> 'ERROR' )
                    lstEmails.add(mail);
            }    // Email Option

            // Dunning Add PDF to Client Account as a file
            if (ma.Status__c <> 'ERROR') {

                ContentVersion conVer = new ContentVersion();
                conVer.ContentLocation = 'S'; // S specify this document is in SF, use E for external files
                conVer.PathOnClient = ma.ZVP_Action_Type__c.Replace('Print', '').replaceall(' ', '-') + '.pdf'; // The files name, extension is very important here which will help the file in preview.
                conVer.Title = ma.ZVP_Action_Type__c.Replace('Print', '').replaceall(' ', '-'); // Display name of the files
               	conVer.VersionData = body; // Blob
                insert conVer;
                    
                // First get the content document Id from ContentVersion
                Id conDoc = [SELECT ContentDocumentId FROM ContentVersion WHERE Id =:conVer.Id].ContentDocumentId;
                    
                //Create ContentDocumentLink
                ContentDocumentLink cDe = new ContentDocumentLink();
                cDe.ContentDocumentId = conDoc;
                cDe.LinkedEntityId = a.Id; // you can use objectId,GroupId etc
                cDe.ShareType = 'V'; // Inferred permission, checkout description of ContentDocumentLink object for more details
                cDe.Visibility = 'AllUsers';
                insert cDe;
                
                System.debug('Copy Attached to Account:' + a.name);
            }       // Print Dunning


            if (ma.Status__c <> 'ERROR')
                ma.Status__c = 'SUCCESS';
            ma.ZVP_Process_Attempts__c++;
            ma.ZVP_Sent_Timestamp__c = system.now();


            a.ZVP_Mass_Action_Process__c = null;        // Reset Process
            a.ZVP_Mass_Action_Statement__c = null;
            a.ZVP_Mass_Action_Dunning__c = null;

            //only update if success
            if(ma.Status__c <> 'ERROR'){
                if (ma.ZVP_Queue_Type__c == 'Statement') a.ZVP_Last_Statement_Sent__c = System.today();
                if (ma.ZVP_Queue_Type__c == 'Dunning') a.ZVP_Last_Dunning_Sent__c = System.today();
                if (ma.ZVP_Action_Type__c.contains('Dunning 30')) a.ZVP_Last_Dunning_30__c = system.today();
                if (ma.ZVP_Action_Type__c.contains('Dunning 60')) a.ZVP_Last_Dunning_60__c = system.today();
                if (ma.ZVP_Action_Type__c.contains('Dunning 90')) a.ZVP_Last_Dunning_90__c = system.today();
                if (ma.ZVP_Action_Type__c.contains('Dunning Final')) a.ZVP_Last_Dunning_Final__c = system.today();
            }

            lstacct.add(a);

            // Add to Global List so Can Prepare Batch PDF for Print
            if (ma.ZVP_Action_Type__c.contains('Print') && ma.Status__c <> 'ERROR' ) {
                ma.Status__c = 'PARTIAL';       // So Final Success Update at Finish
                lstOqPrn.add(ma);
            }

            if (ma.Status__c == 'ERROR') {
                Err_Email_Text = Err_Email_Text + '\r\n' +
                        ma.ZVP_Data_Param_1__c + ',' +
                        ma.id + ',' + ma.ZVP_Queue_Type__c + ',' + ma.ZVP_Action_Type__c + ',' +
                        a.Name + ',' + a.zvp_external_id__c + ',' + a.id + ':' +
                        ma.ZVP_Error_Message__c;
            }


            system.debug('Out Queue Processed' + ma.id);
        }    // All Records

        if (lstEmails.size() > 0)
            List<Messaging.SendEmailResult> results = Messaging.sendEmail(lstEmails);       // Send All Email Once After loop


   //     if (lstAtt.size() > 0)
   //         insert lstAtt;
        if (lstoq.size() > 0)
            update lstoq;
        if (lstacct.size() > 0)
            update lstacct;

        if (Err_Email_Text <> null) {
            Err_Email_Text = Err_Email_Text.replaceAll('null','');
            Messaging.SingleEmailMessage errmail = new Messaging.SingleEmailMessage();
            errmail.setToAddresses(new List<string>{'salesforcecrm@valpak.com' });
            errmail.setSubject('[' + Util.GetEnvironment() + '] Error: Salesforce Statement/Dunning Mass Process');
            errmail.setHtmlBody(Err_Email_Text);
            Messaging.sendEmail(new Messaging.SingleEmailMessage[]{  errmail   });
        }
    }       // End of Execute

    public void finish(Database.BatchableContext BC) {
        System.debug('Finish process Started');
       	List<ContentVersion> contentVersions = new List<ContentVersion>();
        List<ContentDocumentLink> contentDocLinks = new List<ContentDocumentLink>();
        Set<Id> acctIds = new Set<id>();
        string Err_Email_Text = null;
        Map<String, List<Account>> mapPrn = New Map<String, List<Account>>();

// Collect All Account Ids and then Read all Accounts/Contacts Info
        for ( ZVP_QO_INTERFACE__c oqp : lstOqPrn) {
            acctIds.add(oqp.ZVP_Related_Record_Id__c);

        }
        Map<ID, Account> mapAcct = new Map<ID, Account>([SELECT Id, Name, ZVP_External_ID__c
                         FROM Account
                        where id in :acctIds]);




        for ( ZVP_QO_INTERFACE__c oqp : lstOqPrn) {
            String key = oqp.ZVP_Data_Param_1__c + ':' + oqp.ZVP_Queue_Type__c + ':' + oqp.ZVP_Action_Type__c;
            List<Account> lstAcct = New List<Account>();
            if (  mapPrn.get(key) != null) {
                lstAcct = mapPrn.get(key);
            }

            Account a = mapAcct.get(oqp.ZVP_Related_Record_Id__c);
            if ( a ==  null ) continue;
            lstAcct.add(a);

            mapPrn.put(key,lstAcct);

        }

        system.debug('Group Map:' + mapPrn);

        String Error_msg = null;
        for (String strKey : mapPrn.keyset()) {
            acctIds.clear();
            List<Account> lstAcct = New List<Account>();
            lstAcct = mapPrn.get(strKey);

            Integer last_counter = 0;

            Integer full_list_index = lstAcct.size() - 1;
            system.debug('Full List Index:' + full_list_index);
            do {
                acctIds.clear();
                for (Integer i = last_counter; i < lstAcct.size(); ) {
                    acctIds.add(lstAcct[i].id);

                    i++;
                    last_counter = i;
                    if (acctIds.size() >= c_noofAccts_in_single_pdf)    break;
                }
                system.debug('Last Counter:' + last_counter);
                 if (acctIds.size() == 0)    break;          // No More Data, so Exit Do loop


                System.debug('Bulk Process Account Ids:' + acctIds);
                System.debug('Bulk Process Account Ids #:' + acctIds.size());
                List<String> keyparts = strKey.split(':');
                PageReference outputpdf;
                Blob body;
                try {


                    outputpdf = Page.StatementsDunningDocument;

                    outputpdf.getParameters().put('ids', json.serialize(acctIds));  // Send Contact Ids
                    outputpdf.getParameters().put('queueType', keyparts[1]);
                    outputpdf.getParameters().put('actionType', keyparts[2]);
                    outputpdf.getParameters().put('renderType', 'pdf');
                    System.debug('outputpdfurl: ' + outputpdf.getUrl());
                    body = outputpdf.getContentAsPDF();

                    // Raise Forceful Error to Test Error Message Emaisl
                 //   Util.ForceRaiseError('Error Generating Bulk Account Statement/Dunning PDF or Other Error-Test');

                } catch (VisualforceException e) {
                    //body = Blob.valueOf('Error Generating Print Bulk PDF');
                    Error_msg = 'Error Generating Print Bulk PDF' + e.getMessage();
                }
                catch (Exception e) {
                    //body = Blob.valueOf('Error Generating Print Bulk PDF or Other Error');
                    Error_msg = e.getMessage();
                }

                Account fran = Util.getFranbyExtId(keyparts[0]);
                if (fran == null)
                    throw new MyException('Franchise Not Found' + keyparts[0]);
				
                system.debug('body: ' + body);
                ContentVersion conVer = new ContentVersion();
                conVer.ContentLocation = 'S'; // S specify this document is in SF, use E for external files
                conVer.PathOnClient = keyparts[2].replaceAll(' ', '-') + '.pdf'; // The files name, extension is very important here which will help the file in preview.
                conVer.Title = keyparts[2].replaceAll(' ', '-'); // Display name of the files
                system.debug('account control: ' + fran.ZVP_Account_Control__c);
                conVer.Description = fran.ZVP_Account_Control__c;     // use to Attach to Account Control
                conVer.VersionData = body; // Blob
                if (Error_msg == null) contentVersions.add(conVer);    // If No Error
                
                
               // Update the Staus of the Queue to Success after Bulk PDF
                for ( ZVP_QO_INTERFACE__c q : lstOqPrn) {
                    Account a = mapAcct.get(q.ZVP_Related_Record_Id__c);
                    if ( q.ZVP_Queue_Type__c  == keyparts[1] &&
                            q.ZVP_Action_Type__c == keyparts[2]) {
                        if (Error_msg == null) {
                            q.Status__c = 'SUCCESS';
                        } Else {
                            q.Status__c = 'ERROR';
                            q.ZVP_Error_Message__c = Error_msg;
                            Err_Email_Text = Err_Email_Text + '\r\n' +
                                    q.ZVP_Data_Param_1__c + ',' +
                                    q.id + ',' + q.ZVP_Queue_Type__c + ',' + q.ZVP_Action_Type__c + ',' +
                                    a.Name + ',' + a.zvp_external_id__c + ',' + a.id + ':' +
                                    q.ZVP_Error_Message__c;
                        }
                    }
                }       // Que Sts
                acctIds.clear();
                Error_msg = null;
               if ( last_counter > full_list_index) break;
        } while ( true );

        if(contentVersions.size() > 0){
            insert contentVersions;
            //create contentdoc links WIP
            set<Id> contentVerIds = CPQ_Utils.getIdSetFromList(contentVersions, 'Id');

            list<ContentVersion> newVersions = [SELECT Id, ContentDocumentId, Description FROM ContentVersion WHERE Id IN: contentVerIds];
            for(ContentVersion cv : newVersions){
                system.debug('content doc id: ' + cv.ContentDocumentId);
                //Create ContentDocumentLink
                ContentDocumentLink cDe = new ContentDocumentLink();
                Id acctcontrol = (Id)cv.Description;
                cDe.ContentDocumentId = cv.ContentDocumentId;
                cDe.LinkedEntityId = acctcontrol; // you can use objectId,GroupId etc
                cDe.ShareType = 'V'; // Inferred permission, checkout description of ContentDocumentLink object for more details
                cDe.Visibility = 'AllUsers';
                contentDocLinks.add(cDe);
            }
            insert contentDocLinks;
            contentVersions.clear();   // Clear Lists
            contentDocLinks.clear();
        }       // Process by Group Key


        if ( lstOqPrn.size() > 0)
            update lstOqPrn;

        if (Err_Email_Text <> null) {
            Err_Email_Text = Err_Email_Text.replaceAll('null','');
            Messaging.SingleEmailMessage errmail = new Messaging.SingleEmailMessage();
            errmail.setToAddresses(new List<string>{'salesforcecrm@valpak.com' });
            errmail.setSubject('[' + Util.GetEnvironment() + '] Error: Salesforce Statement/Dunning Mass Process');
            errmail.setHtmlBody(Err_Email_Text);
            Messaging.sendEmail(new Messaging.SingleEmailMessage[]{  errmail   });
        }

        System.debug('Finish process Ended');
    }

    }
/* Run Following to Execute Once
	Database.executeBatch(new bkgjob_Batch_StatementDunning_Single(), 1);
*/

}