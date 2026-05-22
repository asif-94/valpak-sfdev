public with sharing class ClientSupportController {
    public string sfId;
    
    public ClientSupportController() {
        sfId = ApexPages.currentPage().getParameters().get('sfId');
    }
}