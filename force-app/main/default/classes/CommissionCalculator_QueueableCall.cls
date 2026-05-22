/**
* Created by akantipu on 1/23/2020.
*/

public class CommissionCalculator_QueueableCall implements Queueable,Database.AllowsCallouts {
    Set<ID> sshids = new Set<ID>();
    String callActions;
    String callSource;
    Set<ID> ids = new Set<ID>();

    public CommissionCalculator_QueueableCall(Set<Id> sshids, String Actions, String Source, Set<Id> ids){
        this.sshids = sshids ;
        this.callActions    = Actions;
        this.callSource = Source;
        this.ids = ids;
    }

    public void execute(QueueableContext context) {
        // Call Comm Calculations for each Action in the Order it passed
        for ( String action: callActions.split(','))
            CommissionCalculator.CalculateCommissions( sshIds, action, callSource, ids);

    }

}