public with sharing class QuoteLineDeleteActions_QueueableCall implements Queueable,Database.AllowsCallouts {
    Set<Id> deletedQuoteLineIds = new Set<ID>();
    Set<Id> salesLineHeaderIdsToDelete = new Set<ID>();
    Set<Id> staffSalesHeaderIdsToDelete = new Set<ID>();

    public QuoteLineDeleteActions_QueueableCall(Set<Id> qlids,Set<Id> slhids,Set<Id> sshids) {
        this.deletedQuoteLineIds = qlids;
        this.salesLineHeaderIdsToDelete = slhids;
        this.staffSalesHeaderIdsToDelete = sshids;
    }
    public void execute(QueueableContext context) {
        processDeleteQl(deletedQuoteLineIds,salesLineHeaderIdsToDelete,staffSalesHeaderIdsToDelete);
    }

     public static void processDeleteQl(Set<Id> deletedQuoteLineIds,Set<Id> salesLineHeaderIdsToDelete,Set<Id> staffSalesHeaderIdsToDelete){

        
     // Delete SLH if Not Used in Other QLs
        CPQ_NTASelectionHandler.deleteDistOnQuoteLineDelete(salesLineHeaderIdsToDelete,deletedQuoteLineIds );

  //  if ( deletedQuoteLineIds.size() > 0) {
  //      CommissionCalculator.deleteCommissions(deletedQuoteLineIds, 'Estimated/Earned');
  //  }
    

    if ( staffSalesHeaderIdsToDelete.size() > 0 ) {

        // Delete Commissions
        CommissionCalculator.deleteCommissions(staffSalesHeaderIdsToDelete);   

        // Delete SSH if Not Used in Other QLs
        CPQ_CommissionMgtHelper.deleteStaffSalesHeader(staffSalesHeaderIdsToDelete);

    }



     }
}