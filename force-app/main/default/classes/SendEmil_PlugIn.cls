/*
 * This Apex plug-in for Visual Workflow Send Apex Email with Req Object/Template.
 * Inputs: 
 *    ID (Object ID or Record ID)
 *    SenderEmail 
 *    TemplateName
 *    ToAddresses
 * Outputs:

 */
global with sharing class  SendEmil_PlugIn implements Process.Plugin {

   global Process.PluginResult invoke(Process.PluginRequest request) {    
    

        String SenderEmail = (String) request.inputParameters.get('SenderEmail');
        String SenderName = (String) request.inputParameters.get('SenderName');
        String ToAddresses = (String) request.inputParameters.get('ToAddresses');
        String BccEmail = (String) request.inputParameters.get('BccEmail');
        String mailSubject = (String) request.inputParameters.get('mailSubject');
        String mailTextBody = (String) request.inputParameters.get('mailTextBody');
        String mailHtmlBody = (String) request.inputParameters.get('mailHtmlBody');

                                 
// Prepare the Actual Email with HTML body and Send Email
        Messaging.SingleEmailMessage mail2 = new Messaging.SingleEmailMessage();
        
// Prepare From, To and BCC Addresses       
        system.debug('ToAddresses:' + ToAddresses);
        List<String> toAddresses2 = new list<String>();
        toAddresses2 = ToAddresses.split(',\\s*');
        if ( ToAddresses.substring(0,1) == ',')
            toAddresses2.remove(0);             // Remove fist Blank Email Address
        system.debug('toAddresses2:' + toAddresses2);
        String[] bccAddresses2 = new String[]{BccEmail};

        mail2.setPlainTextBody(mailTextBody);
        mail2.setHtmlBody(mailHtmlBody);
        mail2.setSubject(mailSubject);      
        mail2.setToAddresses(toAddresses2);
        mail2.setSenderDisplayName(SenderName);
        //mail2.setSenderDisplayName('Valpak Salesforce CRM'); 
        mail2.setReplyTo(SenderEmail);
        if (BccEmail != null)
            mail2.setBccAddresses( bccAddresses2 );
        
        Messaging.SendEmailResult[] mail2Result = Messaging.sendEmail(new Messaging.SingleEmailMessage[] {mail2});
        system.debug('Send Email Results:' + mail2Result);
        
        Map<String,Object> result = new Map<String,Object>();
        return new Process.PluginResult(result); 
     
   }    // Invoke process
  
    global Process.PluginDescribeResult describe() {
    
    Process.PluginDescribeResult result = new Process.PluginDescribeResult();
        //Shows the description visible in the Palette tab of the Cloud Flow Designer.
        result.description = 'The Send Email Flow Plug-in Send Apex Email To Addresses with HTML body';
        
        //Setting the 'tag' give the Apex Plug-in as its own section on the Cloud Flow Designer Palette tab.
        // Use this attribute to group related Apex Plug-ins together in the Cloud Flow Designer.
        result.tag = 'Send Apex Email';
        
        //All the Inputs needed, their data type and the requiredness
        result.inputParameters = new List<Process.PluginDescribeResult.InputParameter>{
            new Process.PluginDescribeResult.InputParameter('SenderEmail', 
                Process.PluginDescribeResult.ParameterType.STRING, true),         
            new Process.PluginDescribeResult.InputParameter('SenderName', 
                Process.PluginDescribeResult.ParameterType.STRING, false),         
            new Process.PluginDescribeResult.InputParameter('ToAddresses', 
                Process.PluginDescribeResult.ParameterType.STRING, true) ,                                                 
            new Process.PluginDescribeResult.InputParameter('BccEmail', 
                Process.PluginDescribeResult.ParameterType.STRING, false) ,                                                 
            new Process.PluginDescribeResult.InputParameter('mailTextBody', 
                Process.PluginDescribeResult.ParameterType.STRING, true)  ,                                               
            new Process.PluginDescribeResult.InputParameter('mailHtmlBody', 
                Process.PluginDescribeResult.ParameterType.STRING, true)  ,                                               
            new Process.PluginDescribeResult.InputParameter('mailSubject', 
                Process.PluginDescribeResult.ParameterType.STRING, true)                                                 
                };
        //All the Outputs and their data type
        result.outputParameters = new List<Process.PluginDescribeResult.OutputParameter>{
     //       new Process.PluginDescribeResult.OutputParameter('EmailID', 
     //           Process.PluginDescribeResult.ParameterType.STRING)             
                };
   
        
        return result;
    }
    
    
}   // Plug in Class