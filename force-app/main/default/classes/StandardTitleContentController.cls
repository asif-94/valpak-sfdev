public class StandardTitleContentController {
    
    public Id QuoteId;
    public SBQQ__Quote__c Quote;
    public Boolean IsAmendment { get { return Quote.SBQQ__Type__c == 'Amendment'; } }
    public String Title {
        get{
            return IsAmendment ? 'PARTICIPATION AGREEMENT AMENDMENT' : 'PARTICIPATION AGREEMENT';
        }
    }
    
    public StandardTitleContentController(Id quoteIdParam){
        QuoteId = quoteIdParam;
        StartUp();  
    }
    
    public StandardTitleContentController(ApexPages.StandardController controller) {
        QuoteId = (Id)ApexPages.currentPage().getParameters().get('qid');
        StartUp();        
    }
    
    public void StartUp(){
        Quote = [SELECT Id, SBQQ__Type__c
                 FROM  SBQQ__Quote__c 
                 WHERE Id = :QuoteId];    
    }
}