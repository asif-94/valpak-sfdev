@isTest
private class Test_SendEmil_PlugIn {

    static testMethod void myUnitTest1() {
       
        SendEmil_PlugIn plugin = new SendEmil_PlugIn();
        Map<String,Object> inputParams = new Map<String,Object>();
        

        InputParams.put('SenderEmail', 'test1@yahoo.com');
        InputParams.put('ToAddresses', ',a@b.com,p@b.com' );
        InputParams.put('mailTextBody', 'Adi Test 1 Invoke');
        InputParams.put('mailHtmlBody', 'Adi Test HTML Body Invoke');
        InputParams.put('mailSubject', 'Subject Message');
        InputParams.put('SenderName', 'Display Name');
                                
        Process.PluginRequest request = new Process.PluginRequest(inputParams);           
        
        plugin.invoke(request);
        
        plugin.describe();
        
    }
    
    static testMethod void myUnitTest2() {
       
        SendEmil_PlugIn plugin = new SendEmil_PlugIn();
        Map<String,Object> inputParams = new Map<String,Object>();
        
        InputParams.put('SenderEmail', 'test2@yahoo.com');
        InputParams.put('ToAddresses', 'a@b.com' );
        InputParams.put('BccEmail', 'test@yahoo.com');
        InputParams.put('mailTextBody', 'Adi Test 2 Invoke');
        InputParams.put('mailHtmlBody', 'Adi Test HTML Body Invoke');
        InputParams.put('mailSubject', 'Subject Message');
                                
        Process.PluginRequest request = new Process.PluginRequest(inputParams);           
        
        plugin.invoke(request);
        
        plugin.describe();
        
    }
}