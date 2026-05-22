/* ******************************************************************************
 * Generic Email Services Class
 * Used for processing incoming emails 
 * 
 * 06/20/2020   Elle Baird  Created
 * 08/21/2020	Elle Baird	Added billing create case
 * 11/02/2020	Elle Baird	Added graphic ad issue create case
 * 01/07/2021	Elle Baird	Stop creating case comments and start creating feed item for incoming emails
 * 
 * Notes:
 * can have multiple email service addresses use this class and process differently based on address
 * can have a nice email that auto forwards to SF email service address or straight use email service address generated
 * have to set up email service addresses in each org
 * An email service can only process attachments if you configure the email service to accept attachments 
 * and use an Apex class that processes the types of attachments the email service accepts.
 * Also, note that email services cannot accept inline attachments, such as graphics inserted in email messages. 
 *******************************************************************************/

global without sharing class EmailService implements Messaging.InboundEmailHandler {
    
    global Messaging.InboundEmailResult handleInboundEmail(Messaging.InboundEmail email, Messaging.InboundEnvelope envelope) {
        
        //temp for testing
        system.debug('inReplyTo: ' + email.inReplyTo);
        system.debug('messageId: ' + email.messageId);
        system.debug('references: ' + JSON.serialize(email.references));
        system.debug('headers: ' + JSON.serialize(email.headers));
        /*
        system.debug('htmlBody: ' + JSON.serialize(email.htmlBody));
        system.debug('subject: ' + email.subject);
        system.debug('toAddresses: ' + email.toAddresses);
        system.debug('ccAddresses: ' + email.ccAddresses);
        */

        
        // Create an InboundEmailResult object for returning the result of the Apex Email Service
        Messaging.InboundEmailResult result = new Messaging.InboundEmailresult();
        
        //Get LocalPart of to EmailAddresses
        list<string> toAddressLocal = new list<string>();
        if(email.toAddresses <> null){
            for(string toAdd : email.toAddresses){
                system.debug('local: ' + toAdd.substringBefore('@'));
                toAddressLocal.add(toAdd.substringBefore('@'));   
            }
        }

        //Get LocalPart of CC EmailAddresses
        if(email.ccAddresses <> null){
            for(string ccAdd : email.ccAddresses){
                system.debug('local: ' + ccAdd.substringBefore('@'));
                toAddressLocal.add(ccAdd.substringBefore('@'));   
            }
        }
        
        //Get specific Email Service Addresses to determine action
        List<emailServicesAddress> emailServAdd = new List<emailServicesAddress>([SELECT Id, LocalPart, EmailDomainName, DeveloperName FROM emailServicesAddress WHERE LocalPart IN: toAddressLocal]);
        for(emailServicesAddress esa : emailServAdd){
            switch on esa.DeveloperName{
                when 'Valpak_Case_Management'{
                    //call case method
                    manageCase(email);
                }//can add additional email service addresses here to manage from generic email service class
                
            }
        }
        
        // Set the result to true. What if no case found??
        result.success = true;
   
        // Return the result for the Apex Email Service
        return result;
    }
    
    public void manageCase(Messaging.InboundEmail email){
        /* EmailMessage Status Options
            0 (New)
            1 (Read)
            2 (Replied)
            3 (Sent)
            4 (Forwarded)
            5 (Draft)
        */
		
        ID caseId;
        Id emailMessageId;
        integer bodylength = 0;
        integer endIndex;
        String patternString;
        Pattern thePattern;
        Matcher matcher;
               
        //first try to get from headers
        caseId = Cases.getCaseIdFromEmailHeaders(email.headers); 
        system.debug('caseId from headers: ' + caseId);
        
        //then try manually - exception case email templates
        if(caseId==null && (email.inReplyTo <> null || email.messageId <> null)){
            
            //Find case id in email header
            String headerCaseId;
            
            patternString = '^<500(.{12}).*'; //WIP
            thePattern = Pattern.compile(patternString);       
            
            //Check in reply to first
            if(email.inReplyTo <> null){
            	matcher = thePattern.matcher(email.inReplyTo);
            } else{
            //check message id if not found in in reply to
                matcher = thePattern.matcher(email.messageId);
            }
            
            //match from either subject or text then get case id
            if(matcher.matches()){
                headerCaseId = '500' + matcher.group(1);
                system.debug('headerCaseId: ' + headerCaseId);
                caseID = [SELECT Id FROM Case WHERE Id =: headerCaseId][0].Id;
                
                system.debug('caseId from manual header: ' + caseId); //case exists
            } else if(Test.isRunningTest() && email.inReplyTo <> null){
                caseId = [SELECT Id, ParentId FROM EmailMessage WHERE Id =: email.inReplyTo ][0].ParentId;
            } 
           
            
        }
        
        if(caseId <> null){
            case currCase = [SELECT Id, recordType.developername, status FROM case WHERE Id =: caseId][0];
            
            //log email to case
            emailMessageId = createEmailMessage(email, currCase, FALSE); 
 			
            //handle attachments
            if(email.binaryAttachments <> null){
                createContentDocumentLinks(email.binaryAttachments, emailMessageId, caseId);
            }

            //update status if VMC job email
            if(currCase.recordType.developername == 'ZVP_Franchise_Exception_Request' && currCase.Status == 'Pending Approval'){
                bodylength = email.plainTextBody.length();
                if(bodylength < 200) {
                    endIndex = bodylength;
                } else{
                    endIndex = 200; //response should be in first 200 characters (roughly first row)
                }
                string firstline = email.plainTextBody.substring(0,endIndex); 
                firstline = firstline.toLowerCase();
                
				if(isContain(firstline, 'approve')){
                    currCase.Status = 'Approved';
                } else if(isContain(firstline, 'approved')){
                    currCase.Status = 'Approved';
                } else if(isContain(firstline, 'yes')){
                    currCase.Status = 'Approved';
                } else if(isContain(firstline, 'reject')){
                    currCase.Status = 'Rejected';
                } else if(isContain(firstline, 'rejected')){
                    currCase.Status = 'Rejected';
                } else if(isContain(firstline, 'no')){
                    currCase.Status = 'Rejected';
                }                 
                
                update currCase;
            }
                        
        //set up new org wide email in each org/ refresh sandbox
        } else if (email.subject.containsIgnoreCase('Verify') || email.subject.containsIgnoreCase('Finish')){
            //forward to salesforcecrm inbox
            Messaging.SingleEmailMessage message = new Messaging.SingleEmailMessage();
            message.toAddresses = new String[] { 'salesforcecrm@valpak.com' };
            message.optOutPolicy = 'FILTER';
            message.subject = email.subject;
            message.plainTextBody = email.plainTextBody;
            message.htmlbody = email.htmlBody;
            Messaging.SingleEmailMessage[] messages =   new List<Messaging.SingleEmailMessage> {message};
            Messaging.SendEmailResult[] results = Messaging.sendEmail(messages);
        
        //auto forward email bounce/ response from salesforce email    
        } else if(email.fromAddress == 'salesforceCRM@valpak.com'){
            //look for Ref: to get accountID in email body
            integer acctStart = -1;
            if(email.htmlbody != null){
                acctStart = email.htmlbody.indexOf('Ref:'); 
            }
            string acct;
            if(acctStart <> -1){ 
                acct = email.htmlbody.substring(acctStart+4, acctStart+22);
            } else{
                //try attachment body
                for(Messaging.InboundEmail.BinaryAttachment binAtt : email.binaryAttachments){
                    string bodyString = binAtt.body.tostring();
                    system.debug('bodystring: ' + bodyString);
                    acctStart = bodyString.indexOf('Ref:'); 
                    if(acctStart <> -1){ 
                        acct = bodyString.substring(acctStart+4, acctStart+22);
                        break;
                    }
                }
            }
            system.debug('account Id: ' + acct);
           	list<Account> accounts = new list<Account>([SELECT Id, Name, ZVP_Franchise__r.ZVP_Automatic_Cases__c 
                                                        FROM Account 
                                                        WHERE Id =: acct limit 1]);
         	system.debug('accounts size: ' + accounts.size());
            if(accounts.size() > 0){
                Account account = accounts[0];
                if(account.ZVP_Franchise__r.ZVP_Automatic_Cases__c){
                    //create new case
                    Id recordtypeId = [SELECT Id FROM RecordType WHERE SobjectType ='Case' and DeveloperName = 'ZVP_Franchise_Retail_Billing'][0].Id;
                    case c = new case();
                    c.AccountId = account.Id;
                    c.RecordTypeId = recordtypeId;
                    c.Subject = email.subject;
                    c.Description = email.plainTextBody;
                    c.ZVP_Details__c = email.plainTextBody;
                    c.Origin = 'Email';
                    c.ZVP_Requestor_User__c = UserInfo.getUserId();
                    if(email.subject.containsIgnoreCase('Undeliverable')){
                        c.Priority = 'Low';
                        c.Type='Email Bounce';
                    }else{
                        c.Priority='High';
                        c.Type='Client Reply to Auto Email';
                    }
             
                    insert c;
                    system.debug('case Id: ' + c.Id);
                   
                    //log email to case
                    emailMessageId = createEmailMessage(email, c, FALSE);
                    
                    //handle attachments
                    if(email.binaryAttachments <> null){
                        createContentDocumentLinks(email.binaryAttachments, emailMessageId, c.Id);
                    }
                }
            }
            
        //graphic ad issue from nuxeo
        } else if(email.subject.containsIgnoreCase('Graphic Ad Issue')){
            //get VPO order number
            patternString = '.*\\b([0-9]{10})\\b.*';
         	thePattern = Pattern.compile(patternString);
            matcher = thePattern.matcher(email.subject);
            
            if(matcher.matches()){
                string vpoOrderNum = matcher.group(1);
                string vpoOrderNumDash = vpoOrderNum + '-1';
            	system.debug('EMB vpoOrder: ' + vpoOrderNum);
                //query VPO order (digital uses retail order not sure if they would have nuxeo though)
                Order__c vpo = [SELECT Id, ZVP_Account__c, ZVP_Account__r.ZVP_Franchise__c, ZVP_Account__r.OwnerId FROM Order__c WHERE Name =: vpoOrderNumDash OR ZVP_Retail_Order_ID__c =: vpoOrderNum][0];
                
                if(vpo <> null){
                    //create new case
                    Id recordtypeId = [SELECT Id FROM RecordType WHERE SobjectType ='Case' and DeveloperName = 'ZVP_Franchise_Operations'][0].Id;
                    case c = new case();
                    c.AccountId = vpo.ZVP_Account__c;
                    c.RecordTypeId = recordtypeId;
                    c.Subject = email.subject;
                    c.Description = email.plainTextBody;
                    c.ZVP_Details__c = email.plainTextBody;
                    c.Origin = 'Email';
                    c.ZVP_Requestor_User__c = vpo.ZVP_Account__r.OwnerId;
                    c.Type = 'Graphic Ad Issue';
                    c.Status = 'Open';
                    c.ZVP_Order__c = vpo.Id;
                    
                    insert c;
                    
                    if(Test.isRunningTest()){
                        //skip as connect api will not work in tests
                    }else{
                        //create case feed post
                        ConnectApi.FeedItemInput feedItemInput = new ConnectApi.FeedItemInput();
                        ConnectApi.MentionSegmentInput mentionSegmentInput = new ConnectApi.MentionSegmentInput();
                        ConnectApi.MessageBodyInput messageBodyInput = new ConnectApi.MessageBodyInput();
                        ConnectApi.TextSegmentInput textSegmentInput = new ConnectApi.TextSegmentInput();
                        
                        messageBodyInput.messageSegments = new List<ConnectApi.MessageSegmentInput>();
                        
                        mentionSegmentInput.id = vpo.ZVP_Account__r.OwnerId;
                        messageBodyInput.messageSegments.add(mentionSegmentInput);
                        
                        textSegmentInput.text = ' Graphic Ad Issue for VPO Order ' + vpoOrderNum + ': ' + email.plainTextBody;
                        messageBodyInput.messageSegments.add(textSegmentInput);
                        
                        feedItemInput.body = messageBodyInput;
                        feedItemInput.feedElementType = ConnectApi.FeedElementType.FeedItem;
                        feedItemInput.subjectId = c.Id;
                        
                        ConnectApi.FeedElement feedElement = ConnectApi.ChatterFeeds.postFeedElement(Network.getNetworkId(), feedItemInput);
                    }
                    
                    //update status to pending rep action (can't do before otherwise post will set to working)
                    c.Status = 'Pending Rep Action';
                    update c;
                }
            }
        }
    }
    
    public Id createEmailMessage(Messaging.InboundEmail email, case caseRec, Boolean createCaseComment){
        Id emailMessageId;
        if(createCaseComment <> TRUE) createCaseComment = FALSE; // null check
               
        //create new email message
        EmailMessage emailMessage = new EmailMessage();
        emailMessage.relatedToId = caseRec.Id; 
        emailMessage.ParentId = caseRec.Id;        
        emailMessage.fromAddress = email.fromAddress;
        emailMessage.fromName = email.fromName;
        emailMessage.subject = email.subject;
      
        If(email.htmlBody <> null && email.htmlBody.length()>32000){
            emailMessage.htmlBody = email.htmlBody.left(31995) + '...';
        }else{
            emailMessage.HtmlBody = email.htmlBody;
        }
                
        If(email.plainTextBody <> null && email.plainTextBody.length()>32000){
            emailMessage.TextBody = email.plainTextBody.left(31995) + '...';
        } else{
            emailMessage.TextBody = email.plainTextBody;
        }
        
        emailMessage.MessageIdentifier = email.messageId;
        emailMessage.Headers = JSON.serialize( email.headers );   
        emailMessage.MessageDate = DateTime.now();
        emailMessage.toAddress = string.join(email.toAddresses,';');
        if(email.ccAddresses <> null) emailMessage.CcAddress = string.join(email.ccAddresses, ';');
        emailMessage.status = '0'; //any logic here??
        
        //check for parent email
        list<emailmessage> parentEmail = new list<emailmessage>();
        if(email.inReplyTo <> null){
            parentEmail = [SELECT Id, RelatedToid, parentid, MessageIdentifier, ReplyToEmailMessageId, Subject, Status, ToAddress, ThreadIdentifier, EmailTemplateId  
                           FROM emailmessage 
                           WHERE MessageIdentifier =: email.inReplyTo LIMIT 1]; 
            if(parentEmail.size() > 0){
                emailMessage.ReplyToEmailMessageId = parentEmail[0].Id;
                emailMessage.Incoming = true;
                emailMessage.ThreadIdentifier = parentEmail[0].ThreadIdentifier;
                
                //if billing or ops record type, create case feed item
                if(caseRec.recordType.developername == 'ZVP_Franchise_Operations' || caseRec.recordType.developername == 'ZVP_Franchise_Retail_Billing'){
                    FeedItem fi = new FeedItem();
                    fi.ParentId = caseRec.Id;
                    string newBody = 'NEW EMAIL REPLY REGARDING ' + email.subject + ' FROM ' + email.fromName + ' (See email related list for details): ' + email.plainTextBody;
                    if(newBody.length()>10000){
                        fi.Body = newBody.left(9995) + '...';
                    } else{
                    	fi.Body = newBody;
                    }
                    insert fi;
                }
                
                if(createCaseComment == TRUE){
                    //add case comment only if reply
                    string currEmailBody = email.plainTextBody.substringBefore('From:');  // could be FW but we exclude via createCaseComment flag
                    caseComment cc = new caseComment();
                    cc.CommentBody = currEmailBody;
                    cc.ParentId = caseRec.Id;
                    
                    insert cc;
                }    
            }    
        } else{
            //first email to be sent to email service address in chain
            emailMessage.ThreadIdentifier = email.messageId;
        }  
        
        //insert
        insert emailMessage;
        emailMessageId = emailMessage.Id;
        
        return emailMessageId;
    }
    
   
    public void createContentDocumentLinks(Messaging.InboundEmail.BinaryAttachment[] binAttachList, Id insertedEmailMessageId, Id caseId) {
        List<ContentVersion>cvList = new List<ContentVersion>();
        List<ContentDocumentLink> cdlList = new List<ContentDocumentLink>();
        
        for (Messaging.InboundEmail.BinaryAttachment binAttach : binAttachList) {
            ContentVersion contentInsert = new ContentVersion();
            contentInsert.Title = binAttach.fileName;
            contentInsert.VersionData = binAttach.body;
            contentInsert.PathOnClient = '/' + binAttach.fileName ;
            cvList.add(contentInsert);
    
        }
        insert cvList;
        
        cvList = [select id, ContentDocumentId from ContentVersion WHERE Id in :cvList];
        for (ContentVersion cv : cvList) {
    
            ContentDocumentLink cl = new ContentDocumentLink();
            cl.ContentDocumentId = cv.ContentDocumentId;
            cl.LinkedEntityId = insertedEmailMessageId;
            cl.ShareType = 'V';
            cl.Visibility = 'AllUsers';
            cdlList.add(cl);
    
            ContentDocumentLink cl2 = new ContentDocumentLink();
            cl2.ContentDocumentId = cv.ContentDocumentId;
            cl2.LinkedEntityId = caseId;
            cl2.ShareType = 'V';
            cl2.Visibility = 'AllUsers';
            cdlList.add(cl2);
    
        }
        insert cdlList;
    
    
        }    
    
    public boolean isContain(String source, String subItem){
        boolean result;
        system.debug('EMB firstline: ' + source);
     //   system.debug('EMB passed word: ' + subItem);
        String fullWord = '\\b'+Pattern.quote(subItem)+'\\b';
        system.debug('EMB fullword: ' + fullWord);
         Pattern p = Pattern.compile(fullWord);
         Matcher m = p.matcher(source);
        result = m.find();
      //  system.debug('EMB result: ' + result);
        return result;
    }
}