/**
 * Created by akantipu on 4/14/2020.
 */

public  class userInactivateProcess {
    @InvocableMethod(label='User Inactivate Process')
    public  static void   userInactivateProcess( List<ID> ids ) {

        // Delete Non Profile Based Permission Sets for this User
        delete  [ select Id from PermissionSetAssignment
                where AssigneeId in :ids
                and ( Not  PermissionSet.Name Like 'X00%')];

        // Delete Permission Set Licenses Assigned to User
        delete [ select Id from PermissionSetLicenseAssign where AssigneeId in :ids];
        
    }
}