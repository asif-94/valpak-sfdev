/**
 * Created by akantipu on 6/3/2019.
 */
public with sharing class bkgjobHandlerBulkRollUp implements bkgjobHandlerInterface, Database.RaisesPlatformEvents {

    public void ProcessData(){

    }
    public void ProcessData (String Rkey){
        ZVP_Call_Custom_RollUp.Bulk_RollUp_Call(Rkey);
    }


}