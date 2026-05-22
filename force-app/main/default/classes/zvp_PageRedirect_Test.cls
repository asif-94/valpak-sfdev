/**
 * Created by akantipu on 11/5/2019.
 */

@IsTest
private class zvp_PageRedirect_Test {
    @IsTest
    static void testBehavior() {
        Valpak__c vp = new Valpak__c();
        vp.Valpak_Server_URL__c = 'test.valpak.com';
        vp.Web_Service_Password__c = 'test';
        vp.Web_Service_Username__c = 'test';
        vp.ZVP_BlueVue_Site_URL__c = 'www.valpak.com';
        vp.ZVP_Virtual_Env_Site_URL__c = 'www.valpak.com';
        insert vp;

        zvp_PageRedirect bv = new zvp_PageRedirect();
        PageReference p = bv.bluevue_urlRedirection();
        PageReference q = bv.virtualEnv_urlRedirection();
        PageReference r = bv.vcutovuti_urlRedirection();
        PageReference s = bv.VaplpakUniversityTovuti_Redirection();
    }
}