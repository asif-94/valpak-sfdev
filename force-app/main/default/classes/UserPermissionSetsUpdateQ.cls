public without sharing class UserPermissionSetsUpdateQ implements Queueable {
    List<PermissionSetAssignment> lstPSAInsert = new List<PermissionSetAssignment>();
    List<PermissionSetAssignment> lstPSAdelete = new List<PermissionSetAssignment>();
  
    public UserPermissionSetsUpdateQ(List<PermissionSetAssignment> psins , List<PermissionSetAssignment> psdel) {
        this.lstPSAInsert = psins;
        this.lstPSAdelete = psdel;
    }
    public void execute(QueueableContext context) {
        if ( this.lstPSAInsert.size() > 0 ){
            system.debug('Auto Assign Final List:' + this.lstPSAInsert);
            insert this.lstPSAInsert;
        }
        if ( this.lstPSAdelete.size() > 0 ){
            delete this.lstPSAdelete;
        }  
    }
}