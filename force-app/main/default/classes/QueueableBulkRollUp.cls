public with sharing class QueueableBulkRollUp implements Queueable,Database.AllowsCallouts {
    String RollUpKey;

    public QueueableBulkRollUp(String Rkey) {
        this.RollUpKey = Rkey;
    }
    public void execute(QueueableContext context) {
        ZVP_Call_Custom_RollUp.Bulk_RollUp_Call(this.RollUpKey);
    }
}