/**
 * Created by austinturner on 3/23/18.
 */
({
    afterRender: function (component, helper) {
        this.superAfterRender();
    },

    unrender: function(component) {
        this.superUnrender();

        window.removeEventListener('click', component.onSearchClose);
    }

})