public with sharing class zvp_PageRedirect {

    public PageReference bluevue_urlRedirection() {
        
        string url = Valpak__c.getInstance().ZVP_BlueVue_Site_URL__c;
        
            PageReference page = new PageReference(url);
            page.setRedirect(true);
            return page;
          
    }

    public PageReference virtualEnv_urlRedirection() {
        
        string url = Valpak__c.getInstance().ZVP_Virtual_Env_Site_URL__c;
        
            PageReference page = new PageReference(url);
            page.setRedirect(true);
            return page;
          
    }

    public PageReference vcutovuti_urlRedirection() {

        String url = 'https://vcu.tovuti.io/';
        PageReference page = new PageReference(url);
        page.setRedirect(true);
        return page;
    }


    public PageReference VaplpakUniversityTovuti_Redirection() {
        String url = 'https://valpakuniversity.tovuti.io/component/axs/?view=sso_config&id=4&forward=https%3A%2F%2Fvalpakuniversity.tovuti.io%2F';
        PageReference page = new PageReference(url);
        page.setRedirect(true);
        return page;
    }
}