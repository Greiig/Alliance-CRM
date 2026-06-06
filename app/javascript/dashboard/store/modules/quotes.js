const state = {
  newLeadCount: 0,
};

export const getters = {
  getNewLeadCount: _state => _state.newLeadCount,
};

export const actions = {
  async fetchNewLeadCount({ commit }, accountId) {
    try {
      const { data } = await axios.get(
        `/api/v1/accounts/${accountId}/quotes?status=new_lead`
      );
      const count = Array.isArray(data) ? data.length : 0;
      commit('SET_NEW_LEAD_COUNT', count);
    } catch {
      commit('SET_NEW_LEAD_COUNT', 0);
    }
  },
};

export const mutations = {
  SET_NEW_LEAD_COUNT(_state, count) {
    _state.newLeadCount = count;
  },
};

export default {
  namespaced: true,
  state,
  getters,
  actions,
  mutations,
};
