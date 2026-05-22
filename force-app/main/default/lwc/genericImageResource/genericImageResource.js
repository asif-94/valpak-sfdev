import { LightningElement, api } from 'lwc';

export default class GenericImageResource extends LightningElement {
    @api imageResourceName; // Static resource name without file extension
    @api fileName; // Image file name like "banner1.png"
    @api altText = 'Image';

  get imageUrl() {
    const url = `/resource/${this.imageResourceName}/${this.fileName}`;
    console.log('Image URL:', url);
    return url;
}
}