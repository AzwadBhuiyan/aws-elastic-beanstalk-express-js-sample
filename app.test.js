const request = require('supertest');
const app = require('./app');

describe('GET /', () => {
    it('answers with "Hello World!"', async () => {
        const response = await request(app).get('/');
        expect(response.statusCode).toBe(200);
        expect(response.text).toBe('Hello World!');
    });

    it('answers 404 for a page that does not exist', async () => {
        const response = await request(app).get('/missing');
        expect(response.statusCode).toBe(404);
    });
});
