@isTest
public class EmailServiceTest {
     
    @testSetup
    static void createCase(){
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        Account a = testData.account;
        Id recordtype = [SELECT Id FROM RecordType WHERE sobjecttype = 'Case' AND developername = 'ZVP_Franchise_Exception_Request'][0].Id;      
        
        //create case      
        case c = new case();
        c.AccountId = a.Id;
        c.subject = 'Test Case';
        c.RecordTypeid = recordtype;
        c.status = 'Pending Approval';
        c.ZVP_Requestor_User__c = UserInfo.getUserId();
        insert c;
        
        //create vpo order
        Order__c vpo = new Order__c();
        vpo.ZVP_Account__c = a.Id;
        vpo.Name = '9876543210-1';
        insert vpo; 
        

        
        
    }
    
    
    
    @isTest
    static void testCaseEmail() {
        case c = [SELECT Id FROM Case WHERE subject = 'Test Case' LIMIT 1][0];
        String caseId = c.id;
        system.debug('Case Id:' + caseId);
        List<emailServicesAddress> emailServAdd = new List<emailServicesAddress>([SELECT Id, LocalPart, EmailDomainName, DeveloperName 
                                                                                  FROM emailServicesAddress 
                                                                                  WHERE Function.FunctionName = 'Valpak Email Service']);
        List<string> toEmails = new List<string>();
        for(emailServicesAddress esa : emailServAdd){
            toEmails.add(esa.localPart + '@' + esa.emailDomainName);
        }
        
        List<string> ccEmails = new List<string>();
        ccEmails.add('Test@email.com');   
        
        //create mock outgoing email
        EmailMessage emailMessage = new EmailMessage();
        emailMessage.relatedToId = caseId; 
        emailMessage.ParentId = caseId;        
        emailMessage.subject = 'Case Info';
        emailMessage.fromname = 'Test Test';
        emailMessage.fromAddress = 'Test@email.com';
        emailMessage.TextBody = 'No';
        emailMessage.htmlbody = 'No';
        emailMessage.toAddress = string.join(toEmails,';');
        
        insert emailMessage;
        system.debug('outgoing email: ' + emailMessage.Id);

        Messaging.InboundEmail email = new Messaging.InboundEmail() ;
        Messaging.InboundEnvelope env = new Messaging.InboundEnvelope();

        email.subject = 'Case Info';
        email.fromname = 'Test Test';
        email.ccAddresses = ccEmails;
        email.fromAddress = 'Test@email.com';
        email.plainTextBody = 'No';
        email.htmlbody = 'No';
        email.toAddresses = toEmails;
		email.headers=new Messaging.InboundEmail.Header[1];     
        email.inReplyTo = emailMessage.Id;
        
        // add an Binary attachment
        Messaging.InboundEmail.BinaryAttachment attachment = new Messaging.InboundEmail.BinaryAttachment();
        attachment.body = blob.valueOf('my attachment text');
        attachment.fileName = 'textfileone.txt';
        attachment.mimeTypeSubType = 'text/plain';
        email.binaryAttachments = new Messaging.inboundEmail.BinaryAttachment[] { attachment };
        
        
        EmailService emailProcess = new EmailService();
        emailProcess.handleInboundEmail(email, env);
        
        //confirm emailmessage created related to case id
        List<emailMessage> savedEmails = new List<emailMessage>();
        savedEmails = [SELECT Id FROM emailMessage WHERE RelatedToid = :caseId];
        system.assert(savedEmails.size() > 0);
    }    
    
  
    @isTest
    static void testNewCase() {
    	Account franchise = [SELECT Id, Name, ZVP_Automatic_Cases__c FROM Account WHERE Type='Franchise'][0];
        franchise.ZVP_Automatic_Cases__c = true;
        Update franchise;
        system.debug('franchise Id: ' + franchise.Id);
        Account act = [SELECT Id, Name FROM Account WHERE Type='Client' and ZVP_Franchise__c = :franchise.Id][0];
        List<emailServicesAddress> emailServAdd = new List<emailServicesAddress>([SELECT Id, LocalPart, EmailDomainName, DeveloperName 
                                                                                  FROM emailServicesAddress 
                                                                                  WHERE Function.FunctionName = 'Valpak Email Service']);
        List<string> toEmails = new List<string>();
        for(emailServicesAddress esa : emailServAdd){
            toEmails.add(esa.localPart + '@' + esa.emailDomainName);
        }
        
        
        Messaging.InboundEmail email = new Messaging.InboundEmail() ;
        Messaging.InboundEnvelope env = new Messaging.InboundEnvelope();
        
        Messaging.InboundEmail.Header hditem= new Messaging.InboundEmail.Header(); 
        hditem.name='Date'; 
        hditem.value='Tue, 28 Apr 2021 14:08:37 -0700'; 
        email.headers=new Messaging.InboundEmail.Header[1]; 
        email.headers[0]=hditem;
        
        email.subject = 'Undeliverable receipt for '+ franchise.Name;
        email.fromname = 'Test Test';
        email.fromAddress = 'salesforceCRM@valpak.com';
        email.plainTextBody = 'Note';
        email.htmlBody = 'Note Ref:' + act.Id; 
        email.toAddresses = toEmails;
        
        // add an Binary attachment
        Messaging.InboundEmail.BinaryAttachment attachment = new Messaging.InboundEmail.BinaryAttachment();
        attachment.body = blob.valueOf('my attachment text');
        attachment.fileName = 'textfileone.txt';
        attachment.mimeTypeSubType = 'text/plain';
        email.binaryAttachments = new Messaging.inboundEmail.BinaryAttachment[] { attachment };
        
        
        EmailService emailProcess = new EmailService();
        emailProcess.handleInboundEmail(email, env);
        
        List<case> newCases = [SELECT Id, Subject FROM Case WHERE subject =: email.subject];
        system.assert(newCases.size()>0);
    }
    
        @isTest
    static void testNewCase2() {
    	Account franchise = [SELECT Id, Name, ZVP_Automatic_Cases__c FROM Account WHERE Type='Franchise'][0];
        franchise.ZVP_Automatic_Cases__c = true;
        Update franchise;
        system.debug('franchise Id: ' + franchise.Id);
        Account act = [SELECT Id, Name FROM Account WHERE Type='Client' and ZVP_Franchise__c = :franchise.Id][0];
        List<emailServicesAddress> emailServAdd = new List<emailServicesAddress>([SELECT Id, LocalPart, EmailDomainName, DeveloperName 
                                                                                  FROM emailServicesAddress 
                                                                                  WHERE Function.FunctionName = 'Valpak Email Service']);
        List<string> toEmails = new List<string>();
        for(emailServicesAddress esa : emailServAdd){
            toEmails.add(esa.localPart + '@' + esa.emailDomainName);
        }
        
        
        Messaging.InboundEmail email = new Messaging.InboundEmail() ;
        Messaging.InboundEnvelope env = new Messaging.InboundEnvelope();
        
        Messaging.InboundEmail.Header hditem= new Messaging.InboundEmail.Header(); 
        hditem.name='Date'; 
        hditem.value='Tue, 28 Apr 2021 14:08:37 -0700'; 
        email.headers=new Messaging.InboundEmail.Header[1]; 
        email.headers[0]=hditem;
        
        email.subject = 'Undeliverable receipt for '+ franchise.Name;
        email.fromname = 'Test Test';
        email.fromAddress = 'salesforceCRM@valpak.com';
        email.plainTextBody = 'No';
        email.htmlBody = 'No';
        email.toAddresses = toEmails;
        
        // add an Binary attachment
        Messaging.InboundEmail.BinaryAttachment attachment = new Messaging.InboundEmail.BinaryAttachment();
        attachment.body = blob.valueOf('my attachment text Ref:' + act.Id); 
        attachment.fileName = 'textfileone.txt';
        attachment.mimeTypeSubType = 'text/plain';
        email.binaryAttachments = new Messaging.inboundEmail.BinaryAttachment[] { attachment };
        
        
        EmailService emailProcess = new EmailService();
        emailProcess.handleInboundEmail(email, env);
        
        List<case> newCases = [SELECT Id, Subject FROM Case WHERE subject =: email.subject];
        system.assert(newCases.size()>0);
    }
    
     @isTest
    static void testGraphicAdIssue() {
    	
        List<emailServicesAddress> emailServAdd = new List<emailServicesAddress>([SELECT Id, LocalPart, EmailDomainName, DeveloperName 
                                                                                  FROM emailServicesAddress 
                                                                                  WHERE Function.FunctionName = 'Valpak Email Service']);
        List<string> toEmails = new List<string>();
        for(emailServicesAddress esa : emailServAdd){
            toEmails.add(esa.localPart + '@' + esa.emailDomainName);
        }
        
        
        Messaging.InboundEmail email = new Messaging.InboundEmail() ;
        Messaging.InboundEnvelope env = new Messaging.InboundEnvelope();
        
        Messaging.InboundEmail.Header hditem= new Messaging.InboundEmail.Header(); 
        hditem.name='Date'; 
        hditem.value='Tue, 28 Apr 2021 14:08:37 -0700'; 
        email.headers=new Messaging.InboundEmail.Header[1]; 
        email.headers[0]=hditem;
        
        
        email.subject = 'Graphic Ad Issue 9876543210 BIG DEAL';
        email.fromname = 'Test Test';
        email.fromAddress = 'nuxeo@valpak.com';
        email.plainTextBody = 'No';
        email.htmlBody = 'No';
        email.toAddresses = toEmails;
        
        EmailService emailProcess = new EmailService();
        emailProcess.handleInboundEmail(email, env);
        
        List<case> newCases = [SELECT Id, Subject FROM Case WHERE subject =: email.subject];
        system.assert(newCases.size()>0);
    }

}